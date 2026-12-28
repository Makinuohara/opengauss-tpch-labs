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


def state(session, expected):
    session.run("""
SELECT ps_partkey,ps_availqty FROM lab7.tx_stock ORDER BY ps_partkey;
""".strip(), expect=expected)


def clear_fixture(session):
    session.run("""
DELETE FROM lab7.tx_stock WHERE ps_partkey NOT IN (1,2);
UPDATE lab7.tx_stock SET ps_availqty=10*ps_partkey;
""".strip())


def serial_experiments(a, b):
    print("LAB7_1_CHECK_ATOMICITY")
    a.run("SHOW autocommit;", expect=["on"])
    state(a, ["1|10", "2|20"])
    invalid = "UPDATE lab7.tx_stock SET ps_availqty=ps_availqty-15 WHERE ps_availqty<30;"
    a.run(invalid, error="23514")
    state(a, ["1|10", "2|20"])
    a.run("BEGIN;")
    a.run(invalid, error="23514")
    a.run("SELECT count(*) FROM lab7.tx_stock;", error="25P02")
    a.run("ROLLBACK;")
    state(a, ["1|10", "2|20"])

    print("LAB7_2_COMMIT_ROLLBACK")
    a.run("UPDATE lab7.tx_stock SET ps_availqty=11 WHERE ps_partkey=1;")
    state(b, ["1|11", "2|20"])
    a.run("BEGIN;")
    a.run("UPDATE lab7.tx_stock SET ps_availqty=12 WHERE ps_partkey=1;")
    a.run("INSERT INTO lab7.tx_stock VALUES(910001,2,5,0,'rollback');")
    a.run("DELETE FROM lab7.tx_stock WHERE ps_partkey=2;")
    state(a, ["1|12", "910001|5"])
    state(b, ["1|11", "2|20"])
    a.run("ROLLBACK;")
    state(b, ["1|11", "2|20"])
    a.run("BEGIN;")
    a.run("UPDATE lab7.tx_stock SET ps_availqty=13 WHERE ps_partkey=1;")
    a.run("INSERT INTO lab7.tx_stock VALUES(910002,2,6,0,'commit');")
    a.run("DELETE FROM lab7.tx_stock WHERE ps_partkey=2;")
    a.run("COMMIT;")
    state(b, ["1|13", "910002|6"])
    a.run("DELETE FROM lab7.tx_stock WHERE ps_partkey=910002;")
    a.run("INSERT INTO lab7.tx_stock SELECT * FROM lab7.tx_seed WHERE ps_partkey=2;")
    clear_fixture(a)

    print("LAB7_3_TRANSACTIONAL_DDL")
    has_column = """SELECT count(*) FROM information_schema.columns
WHERE table_schema='lab7' AND table_name='tx_stock' AND column_name='lab_memo';"""
    a.run("BEGIN; ALTER TABLE lab7.tx_stock ADD COLUMN lab_memo text;")
    a.run(has_column, expect=["1"])
    a.run("ROLLBACK;")
    b.run(has_column, expect=["0"])
    a.run("BEGIN; ALTER TABLE lab7.tx_stock ADD COLUMN lab_memo text; COMMIT;")
    b.run(has_column, expect=["1"])
    a.run("BEGIN; ALTER TABLE lab7.tx_stock DROP COLUMN lab_memo; ROLLBACK;")
    b.run(has_column, expect=["1"])
    a.run("BEGIN; ALTER TABLE lab7.tx_stock DROP COLUMN lab_memo; COMMIT;")
    b.run(has_column, expect=["0"])

    print("LAB7_4_INSERT_DELETE_VISIBILITY")
    count = "SELECT count(*) FROM lab7.tx_stock WHERE ps_availqty<7;"
    insert = "INSERT INTO lab7.tx_stock VALUES(910001,2,6,0,'insert-delete');"
    delete = "DELETE FROM lab7.tx_stock WHERE ps_partkey=910001;"
    b.run(count, expect=["0"])
    a.run(insert)
    b.run(count, expect=["1"])
    a.run(delete)
    b.run(count, expect=["0"])
    a.run("BEGIN;")
    a.run(insert)
    a.run(count, expect=["1"])
    b.run(count, expect=["0"])
    a.run(delete)
    a.run(count, expect=["0"])
    a.run("COMMIT;")
    b.run(count, expect=["0"])

    print("LAB7_5_SAVEPOINT")
    a.run("BEGIN;")
    a.run("UPDATE lab7.tx_stock SET ps_availqty=17 WHERE ps_partkey=1;")
    a.run("SAVEPOINT partial;")
    a.run("UPDATE lab7.tx_stock SET ps_availqty=25 WHERE ps_partkey=2;")
    state(a, ["1|17", "2|25"])
    a.run("ROLLBACK TO SAVEPOINT partial;")
    a.run("RELEASE SAVEPOINT partial;")
    state(a, ["1|17", "2|20"])
    a.run("COMMIT;")
    state(b, ["1|17", "2|20"])
    clear_fixture(a)

    print("LAB7_6_ABORTED_STATEMENT")
    a.run("BEGIN;")
    a.run("UPDATE lab7.tx_stock SET ps_availqty=17 WHERE ps_partkey=1;")
    a.run("INSERT INTO lab7.tx_stock SELECT * FROM lab7.tx_stock WHERE ps_partkey=2;", error="23505")
    a.run("UPDATE lab7.tx_stock SET ps_availqty=28 WHERE ps_partkey=2;", error="25P02")
    a.run("COMMIT;")
    state(b, ["1|10", "2|20"])


def isolation_experiments(a, b):
    quantity = "SELECT ps_availqty FROM lab7.tx_stock WHERE ps_partkey=1;"
    predicate = "SELECT count(*) FROM lab7.tx_stock WHERE ps_availqty BETWEEN 10 AND 20;"
    for level in ("READ COMMITTED", "REPEATABLE READ", "READ UNCOMMITTED", "SERIALIZABLE"):
        print(f"LAB7_ISOLATION_{level.replace(' ', '_')}")
        clear_fixture(a)
        a.run(f"BEGIN ISOLATION LEVEL {level};")
        shown_level = "repeatable read" if level == "SERIALIZABLE" else level.lower()
        a.run("SHOW transaction_isolation;", expect=[shown_level])
        a.run(quantity, expect=["10"])
        a.run(predicate, expect=["2"])
        b.run("BEGIN;")
        b.run("UPDATE lab7.tx_stock SET ps_availqty=19 WHERE ps_partkey=1;")
        b.run("INSERT INTO lab7.tx_stock VALUES(910001,2,15,0,'phantom-check');")
        a.run(quantity, expect=["10"])
        a.run(predicate, expect=["2"])
        b.run("COMMIT;")
        fresh_snapshots = level in ("READ COMMITTED", "READ UNCOMMITTED")
        a.run(quantity, expect=["19" if fresh_snapshots else "10"])
        a.run(predicate, expect=["3" if fresh_snapshots else "2"])
        a.run("COMMIT;")
        a.run(quantity, expect=["19"])
        a.run(predicate, expect=["3"])

    print("LAB7_LOST_UPDATE")
    clear_fixture(a)
    a.run("BEGIN ISOLATION LEVEL READ COMMITTED;")
    b.run("BEGIN ISOLATION LEVEL READ COMMITTED;")
    old_a = int(a.run(quantity, expect=["10"])[0])
    old_b = int(b.run(quantity, expect=["10"])[0])
    a.run(f"UPDATE lab7.tx_stock SET ps_availqty={old_a+3} WHERE ps_partkey=1;")
    a.run("COMMIT;")
    b.run(f"UPDATE lab7.tx_stock SET ps_availqty={old_b+7} WHERE ps_partkey=1;")
    b.run("COMMIT;")
    a.run(quantity, expect=["17"])
    clear_fixture(a)
    a.run("BEGIN;")
    b.run("BEGIN;")
    a.run("UPDATE lab7.tx_stock SET ps_availqty=ps_availqty+3 WHERE ps_partkey=1;")
    a.run("COMMIT;")
    b.run("UPDATE lab7.tx_stock SET ps_availqty=ps_availqty+7 WHERE ps_partkey=1;")
    b.run("COMMIT;")
    a.run(quantity, expect=["20"])
    clear_fixture(a)
    a.run("BEGIN ISOLATION LEVEL REPEATABLE READ;")
    b.run("BEGIN ISOLATION LEVEL REPEATABLE READ;")
    b.run(quantity, expect=["10"])
    a.run("UPDATE lab7.tx_stock SET ps_availqty=13 WHERE ps_partkey=1;")
    a.run("COMMIT;")
    b.run("UPDATE lab7.tx_stock SET ps_availqty=17 WHERE ps_partkey=1;", error="40001")
    b.run("ROLLBACK;")
    a.run(quantity, expect=["13"])


def wait_for_lock(observer, pid):
    statement = f"""SELECT locktype,mode,granted FROM pg_locks
WHERE pid={pid} AND NOT granted ORDER BY locktype,mode;"""
    for _ in range(30):
        waiting = observer.run(statement)
        if waiting:
            return waiting
        time.sleep(0.1)
    raise RuntimeError(f"Did not observe a lock wait for session {pid}")


def lock_experiments(a, b, observer):
    row1 = "SELECT ps_partkey FROM lab7.tx_stock WHERE ps_partkey=1 FOR UPDATE;"
    row2 = "SELECT ps_partkey FROM lab7.tx_stock WHERE ps_partkey=2 FOR UPDATE;"
    a_pid = int(a.run("SELECT pg_backend_pid();")[0])
    b_pid = int(b.run("SELECT pg_backend_pid();")[0])
    a.run("SHOW deadlock_timeout;")
    a.run("SHOW lockwait_timeout;")
    print("LAB7_ROW_LOCK")
    a.run("BEGIN;")
    a.run(row1, expect=["1"])
    b.run("BEGIN;")
    b.run(row2, expect=["2"])
    b.send(row1)
    wait_for_lock(observer, b_pid)
    a.run("ROLLBACK;")
    verify(b.receive(), expect=["1"])
    b.run("ROLLBACK;")

    print("LAB7_TABLE_LOCK")
    a.run("BEGIN; LOCK TABLE lab7.tx_stock IN ACCESS EXCLUSIVE MODE;")
    b.send("SELECT count(*) FROM lab7.tx_stock;")
    wait_for_lock(observer, b_pid)
    observer.run(f"""SELECT pid,locktype,mode,granted FROM pg_locks
WHERE pid IN ({a_pid},{b_pid}) AND relation='lab7.tx_stock'::regclass ORDER BY granted;""")
    a.run("COMMIT;")
    verify(b.receive(), expect=["2"])

    print("LAB7_DATABASE_SCOPED_ADVISORY_LOCK")
    a.run("BEGIN;")
    a.run("SELECT pg_advisory_xact_lock(571337,7);")
    b.run("BEGIN;")
    b.run("SELECT pg_try_advisory_xact_lock(571337,7);", expect=["f"])
    observer.run(f"""SELECT locktype,database=(SELECT oid FROM pg_database WHERE datname=current_database()),
mode,granted FROM pg_locks WHERE pid={a_pid} AND locktype='advisory';""",
                 expect=["advisory|t|ExclusiveLock|t"])
    a.run("COMMIT;")
    b.run("SELECT pg_try_advisory_xact_lock(571337,7);", expect=["t"])
    b.run("ROLLBACK;")

    print("LAB7_DEADLOCK")
    a.run("SET deadlock_timeout='1500ms';")
    b.run("SET deadlock_timeout='1500ms';")
    a.run("BEGIN;")
    b.run("BEGIN;")
    a.run(row1, expect=["1"])
    b.run(row2, expect=["2"])
    a.send(row2)
    wait_for_lock(observer, a_pid)
    b.send(row1)
    wait_for_lock(observer, b_pid)
    results = [(a, a.receive(), "2"), (b, b.receive(), "1")]
    victims = 0
    for session, lines, key in results:
        if any("40P01" in line for line in lines):
            verify(lines, error="40P01")
            session.run("ROLLBACK;")
            victims += 1
        else:
            verify(lines, expect=[key])
            session.run("COMMIT;")
    if victims != 1:
        raise RuntimeError(f"Expected one deadlock victim, got {victims}")
    print("DEADLOCK_VICTIMS|1")
    clear_fixture(a)


def database_command(database, command):
    done = subprocess.run(gsql(database, stop=True), input=command+"\n",
                          text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if done.returncode:
        raise RuntimeError(f"gsql on {database} failed: {done.stdout}")
    return done.stdout.strip()


def backup_experiment():
    import os

    print("LAB7_LOGICAL_BACKUP_RESTORE")
    restored = f"lab7_restore_{os.getpid()}"
    shell = ["docker", "exec", CONTAINER, "su", "-", "omm", "-c"]
    backup_dir = subprocess.check_output(
        shell+["mktemp -d /tmp/course-lab7.XXXXXXXX"], text=True,
    ).strip()
    if not re.fullmatch(r"/tmp/course-lab7\.[A-Za-z0-9]{8}", backup_dir):
        raise RuntimeError(f"Unexpected backup directory {backup_dir!r}")
    backup = f"{backup_dir}/backup.sql"
    try:
        subprocess.run(shell+[f"gs_dump -p 5432 -n lab7 -F p -f {backup} {DATABASE}"],
                       check=True)
        dump = subprocess.check_output(shell+[f"cat {backup}"])
        print(f"DUMP_BYTES|{len(dump)}")
    finally:
        subprocess.run(shell+[f"rm -f {backup} && rmdir {backup_dir}"], check=True)
    database_command("postgres", f"CREATE DATABASE {restored} DBCOMPATIBILITY 'PG';")
    try:
        restored_output = database_command(restored, dump.decode("utf-8"))
        print(f"RESTORE_OUTPUT|{restored_output}")
        signature_sql = """SELECT count(*),md5(string_agg(
row(t.*)::text,'|' ORDER BY ps_partkey)) FROM lab7.tx_stock AS t;"""
        original = database_command(DATABASE, signature_sql)
        recovered = database_command(restored, signature_sql)
        print(f"BACKUP_SOURCE|{original}")
        print(f"BACKUP_RESTORED|{recovered}")
        if original != recovered or not original.startswith("2|"):
            raise RuntimeError("Restored rows did not match the source")
        check_sql = """SELECT count(*) FROM pg_constraint
WHERE conrelid='lab7.tx_stock'::regclass AND contype IN ('p','c');"""
        if database_command(restored, check_sql) != "2":
            raise RuntimeError("Expected the primary key and CHECK in the restored database")
        print("RESTORED_CONSTRAINTS|2")
    finally:
        database_command("postgres", f"DROP DATABASE {restored};")


def main():
    global CONTAINER, DATABASE
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--container", default=CONTAINER)
    parser.add_argument("--database", default=DATABASE)
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", args.database):
        parser.error("database must be a simple SQL identifier")
    CONTAINER, DATABASE = args.container, args.database

    with ExitStack() as stack:
        a, b, observer = [stack.enter_context(Session(label)) for label in ("A", "B", "M")]
        a.run("CREATE SCHEMA lab7;")
        a.run("""
CREATE TABLE lab7.tx_seed AS
SELECT DISTINCT ON (ps_partkey) * FROM public.partsupp
WHERE ps_partkey IN (1,2) ORDER BY ps_partkey,ps_suppkey;
CREATE TABLE lab7.tx_stock (LIKE public.partsupp);
ALTER TABLE lab7.tx_stock ADD PRIMARY KEY(ps_partkey);
ALTER TABLE lab7.tx_stock ADD CHECK(ps_availqty>=0);
INSERT INTO lab7.tx_stock SELECT * FROM lab7.tx_seed;""")
        clear_fixture(a)
        serial_experiments(a, b)
        isolation_experiments(a, b)
        lock_experiments(a, b, observer)
    backup_experiment()
    print("LAB7_DONE")


if __name__ == "__main__":
    main()
