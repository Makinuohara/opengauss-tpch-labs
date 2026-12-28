"""Run transaction experiments against the local openGauss course container."""
import argparse
import queue
import re
import subprocess
import threading
import time
from contextlib import ExitStack

CONTAINER = "opengauss-tpch-lab"
DATABASE = "tpch_lab"


def gsql(database=None, *, stop=False):
    database = database or DATABASE
    stop_option = " -v ON_ERROR_STOP=1" if stop else ""
    return ["docker", "exec", "-i", CONTAINER, "su", "-", "omm", "-c",
            f"gsql -X -A -t -q -d {database} -p 5432{stop_option} 2>&1"]


class Session:
    def __init__(self, label):
        self.label = label
        self.sequence = 0
        self.pending = None
        self.lines = queue.Queue()

    def __enter__(self):
        self.process = subprocess.Popen(
            gsql(), stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, text=True, encoding="utf-8", bufsize=1,
        )
        threading.Thread(target=self._read, daemon=True).start()
        self.run(r"""\set VERBOSITY verbose
SET statement_timeout='12s';""")
        return self

    def _read(self):
        for line in self.process.stdout:
            self.lines.put(line.rstrip())
        self.lines.put(None)

    def __exit__(self, *_):
        self.process.stdin.close()
        try:
            self.process.wait(timeout=15)
        except subprocess.TimeoutExpired:
            self.process.terminate()
            self.process.wait(timeout=5)
        self.process.stdout.close()

    def send(self, sql):
        if self.pending is not None:
            raise RuntimeError(f"{self.label} already has a query in flight")
        self.sequence += 1
        self.pending = f"__TX_{self.label}_{self.sequence}__"
        print(f"{self.label}> {sql}", flush=True)
        self.process.stdin.write(f"{sql}\n\\echo {self.pending}\n")
        self.process.stdin.flush()

    def receive(self):
        lines = []
        while True:
            line = self.lines.get(timeout=17)
            if line is None:
                raise RuntimeError(f"{self.label} exited: {lines!r}")
            if line == self.pending:
                self.pending = None
                break
            if line:
                lines.append(line)
                print(f"{self.label}< {line}")
        return lines

    def run(self, sql, expect=None, error=None):
        self.send(sql)
        return verify(self.receive(), expect, error)


def verify(lines, expect=None, error=None):
    states = [state[1] for line in lines
              if (state := re.match(r"SQLSTATE:\s+([A-Z0-9]{5})", line))]
    states = [state for state in states if state != "00000"]
    failed = any(line.startswith("ERROR:") for line in lines)
    if failed != bool(error) or states != ([error] if error else []):
        raise RuntimeError(f"Unexpected SQLSTATE for {lines!r}, expected {error!r}")
    if expect is not None and lines != expect:
        raise RuntimeError(f"Expected {expect!r}, got {lines!r}")
    return lines


def wait_for_lock(observer, pid):
    statement = f"""SELECT locktype,mode,granted FROM pg_locks
WHERE pid={pid} AND NOT granted ORDER BY locktype,mode;"""
    for _ in range(30):
        waiting = observer.run(statement)
        if waiting:
            return waiting
        time.sleep(0.1)
    raise RuntimeError(f"Did not observe a lock wait for session {pid}")


import contextlib,io
results=[]
def log(title,*vals):
    results.append(' '.join(str(s) for s in [title,*vals]))
def run_experiments(a,b,m):
    for c in (a,b,m):
        c.run("SET search_path=review7_57,public; SET client_min_messages=warning; SET statement_timeout='60s';")
    a.run("""CREATE TABLE ps AS SELECT * FROM public.partsupp;
ALTER TABLE ps ADD PRIMARY KEY(ps_partkey,ps_suppkey);
ALTER TABLE ps ADD CHECK(ps_availqty>=0);
CREATE TABLE pt AS SELECT * FROM public.part;
ALTER TABLE pt ADD PRIMARY KEY(p_partkey);
CREATE TABLE balance AS SELECT s_suppkey,s_acctbal FROM public.supplier WHERE s_suppkey IN(1,2);""")
    def get(c,sql,want=None):
        out=c.run(sql)
        assert len(out)==1,out
        if want is not None: assert str(want)==out[0],(sql,out,want)
        return out[0]
    s="SELECT count(*),min(ps_availqty),max(ps_availqty) FROM ps WHERE ps_availqty<20;"
    log('== SERIAL ==')
    log('ps|pt',get(a,"SELECT (SELECT count(*) FROM ps),(SELECT count(*) FROM pt);",'160000|40000'))
    log('S1 before: count|min|max',get(a,s,'160000|1|1'))
    bad="UPDATE ps SET ps_availqty=ps_availqty-15 WHERE ps_availqty<20;"
    for mode in ['auto','explicit']:
        if mode=='explicit': a.run('BEGIN;')
        a.run(bad,error='23514')
        if mode=='explicit':
            a.run(s,error='25P02');a.run("ROLLBACK;")
        log('S1',mode,'23514'+('/25P02' if mode=='explicit' else ''),'after',get(a,s,'160000|1|1'))
    s2="SELECT count(*),sum(ps_supplycost) FROM ps WHERE ps_partkey BETWEEN 2020 AND 2022;"
    u="UPDATE ps SET ps_supplycost=200 WHERE ps_partkey BETWEEN 2020 AND 2022;"
    reset="UPDATE ps x SET ps_supplycost=y.ps_supplycost FROM public.partsupp y WHERE x.ps_partkey=y.ps_partkey AND x.ps_suppkey=y.ps_suppkey AND x.ps_partkey BETWEEN 2020 AND 2022;"
    log('S2 mode   before         A after       B before end   B after end')
    for mode in ['auto','rollback','commit']:
        start=get(a,s2,'12|7116.86')
        if mode!='auto':a.run("BEGIN;")
        a.run(u)
        now=get(a,s2,'12|2400.00')
        other=get(b,s2,now if mode=='auto' else start)
        if mode!='auto':a.run(mode+';')
        end=get(b,s2,start if mode=='rollback' else now)
        log('   %-7s %-14s %-13s %-14s %s'%(mode,start,now,other,end))
        a.run(reset)
    a.run("CREATE TABLE ddl_ps AS SELECT * FROM ps WHERE ps_partkey=2022;")
    d="SELECT count(*),count(ps_availqty),sum(ps_availqty) FROM ddl_ps;"
    log('S3 rows|non_null|sum',get(a,d,'4|4|4'))
    for mode in ['rollback','commit']:
        a.run('BEGIN; ALTER TABLE ddl_ps DROP COLUMN ps_availqty; ALTER TABLE ddl_ps ADD COLUMN ps_availqty int;')
        inside=get(a,d,'4|0|')
        a.run(mode+';')
        log('S3',mode,'inside',inside,'outside',get(b,d,'4|4|4' if mode=='rollback' else '4|0|'))
    s4="SELECT count(*) FROM ps WHERE ps_availqty<7;"
    i4="INSERT INTO ps VALUES(2022,2022,6,0,'test row');"
    x4="DELETE FROM ps WHERE ps_partkey=2022 AND ps_suppkey=2022;"
    for mode in ['auto','explicit']:
        if mode=='explicit':a.run('BEGIN;')
        before=get(a,s4,160000);a.run(i4)
        middle=get(a,s4,160001);other=get(b,s4,160001 if mode=='auto' else 160000)
        a.run(x4);after=get(a,s4,160000)
        if mode=='explicit':a.run('COMMIT;')
        log('S4',mode,'A',before,middle,after,'B',other,get(b,s4,160000))
    log('== PART ==')
    def ins(key,size):
        return f"""INSERT INTO pt SELECT {key},p_name,p_mfgr,p_brand,p_type,{size},
 p_container,p_retailprice,p_comment FROM public.part WHERE p_partkey=1;"""
    find="SELECT count(*) FROM pt WHERE p_size=300;"
    for target,v in [('pre',0),('added',1),('gone',0)]:
        a.run('BEGIN; SAVEPOINT pre;')
        pre=get(a,find,0)
        a.run(ins(202200,300)+' SAVEPOINT added;')
        added=get(a,find,1)
        a.run('DELETE FROM pt WHERE p_partkey=202200; SAVEPOINT gone;')
        gone=get(a,find,0)
        a.run(f'ROLLBACK TO SAVEPOINT {target}; COMMIT;')
        after=get(b,find,v)
        log('S5 rollback to %-5s: '%target,pre,added,gone,'->',after)
        if v:log('S5 retained key:',get(b,"SELECT p_partkey,p_size FROM pt WHERE p_size=300;",'202200|300'))
        a.run("DELETE FROM pt WHERE p_partkey=202200;")
    a.run('ALTER TABLE pt ADD CONSTRAINT size_ok CHECK(p_size BETWEEN 1 AND 50);')
    a.run("BEGIN;"); a.run(ins(202201,30))
    c6="SELECT count(*) FROM pt WHERE p_partkey IN (202201,202202);"
    log('S6 size=30 visible inside:',get(a,c6,1))
    a.run(ins(202202,60),error='23514')
    a.run(c6,error='25P02');a.run('ROLLBACK;')
    log('S6 size=60: 23514, read: 25P02, after rollback:',get(b,c6,0))
    get(b,'SELECT count(*) FROM pt;',40000)
    log('== ISOLATION ==')
    key="ps_partkey=2022 AND ps_suppkey=1526"
    read="SELECT ps_availqty FROM ps WHERE "+key+";"
    write="UPDATE ps SET ps_availqty=6 WHERE "+key+";"
    interval="SELECT string_agg(ps_suppkey::text,',' ORDER BY ps_suppkey) FROM ps WHERE ps_partkey=2022 AND ps_suppkey BETWEEN 23 AND 2022;"
    first='23,524,1025,1526';last=first+',2022'
    for iso,mode in [('read committed','RC'),('repeatable read','RR')]:
        start='START TRANSACTION ISOLATION LEVEL '+iso+';'
        before=get(a,read,1)
        a.run(start);b.run(start);a.run(write)
        own=get(a,read,6);other=get(b,read,1)
        b.run('COMMIT;');a.run('ROLLBACK;')
        log(mode,'dirty initial/A/B/rollback',before,own,other,get(b,read,1))
        a.run(start);b.run(start)
        before=get(a,read,1)
        b.run(write+' COMMIT;')
        second=get(a,read,6 if mode=='RC' else 1);a.run('COMMIT;')
        log(mode,'same key first/repeat/new',before,second,get(a,read,6))
        b.run("UPDATE ps SET ps_availqty=1 WHERE "+key+";")
        a.run(start);b.run(start)
        before=get(a,interval,first)
        b.run("INSERT INTO ps VALUES(2022,2022,0,0,'test row'); COMMIT;")
        second=get(a,interval,last if mode=='RC' else first);a.run('COMMIT;')
        log(mode,'range first ',before)
        log(mode,'range repeat',second)
        log(mode,'range new   ',get(a,interval,last))
        b.run(x4)
    log('== LOCK ==')
    pid=int(get(b,"SELECT pg_backend_pid();"))
    apid=int(get(a,"SELECT pg_backend_pid();"))
    rr='BEGIN ISOLATION LEVEL REPEATABLE READ;'
    bysupp="SELECT ps_partkey FROM ps WHERE ps_suppkey={} FOR UPDATE;"
    bypart="SELECT ps_suppkey FROM ps WHERE ps_partkey=2022 FOR UPDATE;"
    a.run(rr);b.run(rr)
    log('A locked supplier=1526:',len(a.run(bysupp.format(1526))))
    b.send(bypart);waiting=wait_for_lock(m,pid)
    log('B part=2022 waits:',*waiting)
    log('A waiting requests:',get(m,f"SELECT count(*) FROM pg_locks WHERE pid={apid} AND NOT granted;",0))
    a.run('COMMIT;')
    log('B obtained:',','.join(sorted(verify(b.receive()),key=int)))
    b.run('COMMIT;')
    a.run(rr);b.run(rr)
    log('A locked supplier=20:',len(a.run(bysupp.format(20))))
    log('B locked part=2022:',len(b.run(bypart)))
    log('B locked supplier=22:',len(b.run(bysupp.format(22))))
    b.run("SET LOCAL update_lockwait_timeout='1800ms'; SET LOCAL lockwait_timeout='1800ms'; SET LOCAL deadlock_timeout='300ms'; SET LOCAL statement_timeout='8s';")
    b.send(bysupp.format(20))
    log('B supplier=20 waits:',*wait_for_lock(m,pid))
    lines=b.receive()
    status=next(y for y in lines if y.startswith('SQLSTATE:'))
    log('B',status,lines[0][:60])
    assert '40P01' not in status
    b.run('ROLLBACK;');a.run('ROLLBACK;')
    log('== ACCOUNT ==')
    amt="SELECT s_suppkey, s_acctbal FROM balance ORDER BY 1;"
    old=a.run(amt)
    a.run('BEGIN; UPDATE balance SET s_acctbal=s_acctbal-50 WHERE s_suppkey=1; SAVEPOINT debit;')
    a.run('UPDATE balance SET s_acctbal=s_acctbal+5 WHERE s_suppkey=2;')
    wrong=a.run(amt);a.run('ROLLBACK TO debit; UPDATE balance SET s_acctbal=s_acctbal+50 WHERE s_suppkey=2;')
    before=b.run(amt,expect=old);a.run('COMMIT;')
    after=b.run(amt)
    log('start',*old);log('A wrong credit',*wrong);log('B before commit',*before);log('B after commit',*after)
    log('sum start|end',get(b,'SELECT (SELECT sum(s_acctbal) FROM public.supplier WHERE s_suppkey IN (1,2)),sum(s_acctbal) FROM balance;'))
    log('== END ==')
with ExitStack() as stack:
    m,a,b=[stack.enter_context(Session(name)) for name in 'MAB']
    m.run('CREATE SCHEMA review7_57;')
    try:
        run_experiments(a,b,m)
    finally:
        for s in [a,b]:
            if s.pending:s.receive()
            s.run('ROLLBACK;')
        m.run('DROP SCHEMA review7_57 CASCADE;')
        m.run("SELECT count(*) FROM pg_namespace WHERE nspname='review7_57';",expect=['0'])
        print('\n'.join(results))
