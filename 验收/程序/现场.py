"""One page per live experiment. Database changes use copies only."""
from pathlib import Path
import os,subprocess as sp,sys,secrets,time,re,signal,shutil
from datetime import datetime

HERE=Path(__file__).resolve().parent
os.chdir(HERE)
CONTAINER='opengauss-tpch-lab'
LIVE=['docker','exec','-i',CONTAINER,'su','-','omm','-c',
      'gsql -X -q -p 5432 -d tpch_lab -P pager=off -v ON_ERROR_STOP=1']
REC=HERE/'实测记录'
REPORT=HERE.parent.parent/'终稿/数据库系统原理课程实验报告（实验1-7）.pdf'
VERSION="SELECT current_database(), split_part(version(),' build',1) AS version;"
def run(args, *,sql=None,timeout=35,env=None):
    a=sp.run(args,input=sql,text=True,stdout=sp.PIPE,stderr=sp.STDOUT,timeout=timeout,env=env)
    if a.returncode:raise RuntimeError(a.stdout.strip()[:800])
    return a.stdout.strip('\n')
def db(sql,timeout=35):
    return run(LIVE,sql="SET client_min_messages=notice;\n"+sql+'\n',timeout=timeout)
def prepare():
    try: run(['docker','info','--format','{{.ServerVersion}}'],timeout=4)
    except (RuntimeError,sp.TimeoutExpired):
        print('正在唤醒 Docker Desktop…',flush=True)
        run(['/usr/bin/open','-gja','Docker'])
        for i in range(36):
            try: run(['docker','info','--format','{{.ServerVersion}}'],timeout=2);break
            except (RuntimeError,sp.TimeoutExpired):time.sleep(1)
    if run(['docker','inspect','-f','{{.State.Running}}',CONTAINER],timeout=6)!='true':
        print('正在启动已有课程容器…',flush=True)
        run(['docker','start',CONTAINER],timeout=20)
    for _ in range(32):
        try:
            out=db(VERSION,timeout=4)
            if 'openGauss' in out and 'tpch_lab' in out:return out
        except (RuntimeError,sp.TimeoutExpired):pass
        time.sleep(.7)
    raise RuntimeError('tpch_lab 暂未就绪')
def jdbc(step):
    # 不改课程账号。随机角色只对这一轮生成的独立副本有权限。
    suffix=secrets.token_hex(6)
    role='show_u_'+suffix
    schema='show_s_'+suffix
    pwd='Dr!6'+secrets.token_hex(12)
    if not Path('Demo.class').exists() or Path('Demo.class').stat().st_mtime<Path('Demo.java').stat().st_mtime:
        run(['javac','-encoding','UTF-8','Demo.java'])
    ddl=f"""BEGIN;
CREATE SCHEMA {schema};
CREATE TABLE {schema}.region_copy AS SELECT * FROM public.region;
ALTER TABLE {schema}.region_copy ADD PRIMARY KEY (r_regionkey);
CREATE TABLE {schema}.ps AS SELECT ps_partkey,ps_suppkey,ps_availqty FROM public.partsupp
 WHERE ps_partkey=2022 AND ps_suppkey=1526;
CREATE ROLE {role} LOGIN PASSWORD '{pwd}';
GRANT CONNECT ON DATABASE tpch_lab TO {role};
GRANT USAGE ON SCHEMA {schema} TO {role};
GRANT SELECT,INSERT,UPDATE,DELETE ON TABLE {schema}.region_copy TO {role};
GRANT SELECT,UPDATE ON TABLE {schema}.ps TO {role};
COMMIT;"""
    cleanup=f"""BEGIN;
DROP TABLE {schema}.ps, {schema}.region_copy;
REVOKE USAGE ON SCHEMA {schema} FROM {role};
DROP SCHEMA {schema};
REVOKE CONNECT ON DATABASE tpch_lab FROM {role};
DROP ROLE {role};
COMMIT;"""
    old=signal.signal(signal.SIGINT,signal.SIG_IGN)
    try:
        try:db(ddl)
        except RuntimeError as e:raise RuntimeError(str(e).replace(pwd,'***')) from None
        try:
            return run(['java','-Djava.util.logging.config.file=logging.properties',
               '-cp','.:驱动/opengauss-jdbc.jar','Demo',str(step)],timeout=20,
               env=dict(os.environ,LAB_USER=role,LAB_JDBC_PASSWORD=pwd,LAB_SCHEMA=schema))
        finally:db(cleanup)
    finally:signal.signal(signal.SIGINT,old)
titles={
 1:'实验一、二  /  订单和明细  ·  JOIN / GROUP BY',
 2:'实验三、四  /  主键约束和 Java JDBC  ·  REGION 副本',
 3:'实验五  /  按订单日期分区  ·  2019 年',
 4:'实验六  /  复合索引的列顺序  ·  固定数量为 24',
 5:'实验七  /  两个事务重读同一行  ·  PARTSUPP 副本',
 6:'建表导入  /  八张业务表  ·  p 主键，f 外键',
 7:'查询 16-2  /  账户余额最高的供应商',
 8:'保存点  /  PART 副本  ·  回到两个不同的位置',
 9:'触发器  /  下单时校验账户余额  ·  阈值 50',
 0:'补充查询  /  用订单 2 运行同一段 SQL',
}
def source(n):
    return HERE/'Demo.java' if n in [2,5] else next(HERE.glob(str(n or 1)+'_*.sql'))
def live(n,order_id=1):
    if n in [2,5]:return jdbc(n)
    sql=source(n).read_text().strip()
    if n==0: sql=sql.replace('orderkey=1','orderkey=2')
    if n==1:sql=sql.replace('orderkey=1','orderkey='+str(int(order_id)))
    out=db(sql,timeout=60)
    if n in (0,1):
        # 两个结果集都由 gsql 直接输出，去掉空行和分页尾注。
        return sql+'\n\n'+'\n'.join(l for l in out.splitlines() if l.strip() and (not l.startswith('(') or '0 rows' in l))
    if n==3:
        excerpt=[l for l in out.splitlines() if any(k in l for k in
           ['Partition Iterator','Iterations:','Partitioned Seq Scan','Selected Partitions:','all_orders']) or re.match(r'^\s*\d+\s*\|',l)]
        return '\n'.join(sql.splitlines()[:3])+'\n\n执行计划节选\n'+'\n'.join(excerpt[:4])+'\n\n全表 / 命中分区 / 年内订单\n'+'\n'.join(excerpt[4:])
    if n==4:
        # 不写死时间和计划。保留两份完整 EXPLAIN，再从各自输出提取扫描节点。
        log=out.split('QUERY PLAN')
        if len(log)!=3:raise RuntimeError('执行计划输出格式发生变化')
        heads=[x for x in sql.splitlines() if x.startswith('CREATE INDEX')]
        lines=['EXPLAIN (ANALYZE, TIMING OFF, BUFFERS)','SELECT * FROM same_lines WHERE l_quantity=24;']
        for head,plan in zip(heads,log[1:]):
            lines+=['',head]
            for row in plan.splitlines():
                if ' Scan ' in row:
                    lines.append('  '+row.split('  (cost=')[0].strip())
                elif 'Total runtime' in row or 'Rows Removed by Filter' in row or 'Heap Blocks' in row:
                    lines.append('  '+row.strip())
            match=re.search(r'actual rows=(\d+)',plan)
            if match:lines.append('  actual rows = '+match.group(1))
        (REC/'最近一次完整计划.txt').write_text(out+'\n')
        return '\n'.join(lines)
    if n==6:return out
    if n==7:return sql+'\n\n'+out
    if n==8:return ('INSERT INTO pt ... ;    -- 202200, size 300\nSAVEPOINT added;\nDELETE FROM pt WHERE p_partkey=202200;\nROLLBACK TO added;\nROLLBACK TO before_insert;\n\n'+out.replace('(1 row)\n','').strip())
    if n==9:return ("BEFORE INSERT ON test_order\nIF balance < 50 THEN RAISE EXCEPTION 'balance below 50'; END IF;\n\n"+'\n'.join(l for l in out.splitlines() if 'implicit index' not in l))

def save_record(n,out):
    (REC/f'{n}.txt').write_text(datetime.now().isoformat(timespec='seconds')+'\n'+out.rstrip()+'\n')
def clear():
    if sys.stdout.isatty(): print('\033[2J\033[H',end='')
def src(n,order_id=1):
    file=source(n)
    content=file.read_text()
    pos=1
    if n in (2,5):
        start='    static void crud' if n==2 else '    static void isolation'
        pos=1+content[:content.index(start)].count('\n')
    if n==0:content=content.replace('orderkey=1','orderkey=2')
    if n==1:content=content.replace('orderkey=1','orderkey='+str(order_id))
    if sys.stdout.isatty():
        sp.run(['/usr/bin/less','-RX','+'+str(pos),'-P空格翻页  /  q 返回'],input=content,text=True)
    else:print(content)
def view(n,out,mode):
    clear()
    print(f'openGauss   /   tpch_lab      {mode}      '+(f'{n} / 5' if n in range(1,6) else '扩展'))
    print(titles[n])
    if n not in (0,1):print('─'*min(72,shutil.get_terminal_size().columns-2))
    print(out.rstrip())
def replay(n):
    t,r=(REC/f'{n}.txt').read_text().split('\n',1)
    return r,'实测回放 '+t[11:]+'（非实时）'
def main():
    if '--record' in sys.argv:
        print(prepare())
        for i in list(range(1,10))+[0]:
            t=time.monotonic()
            out=live(i)
            save_record(i,out)
            print(i,round(time.monotonic()-t,2),out[-90:].strip(),flush=True)
        return
    offline='--offline' in sys.argv
    if not offline:
        print('检查本机 openGauss 连接…',flush=True)
        try:prepare()
        except (RuntimeError,sp.TimeoutExpired,OSError) as why:
            print(str(why)[:165])
            offline=True
    n=1
    order_id=1
    while True:
        if not offline:
            if n==4:print('在临时表中依次建两种索引、运行相同查询，约需 5 秒…',flush=True)
            try:
                out=live(n,order_id)
                mode='实时执行'
            except (RuntimeError,sp.TimeoutExpired,OSError) as why:
                print('本次运行未成功。', str(why)[:250])
                input('回车查看之前的实测记录 ')
                out,mode=replay(n)
        else:out,mode=replay(n)
        while True:
            view(n,out,mode)
            nxt=n+1 if 1<=n<5 else 1
            print()
            msg='下一项' if n in range(1,5) else '回到第 1 项'
            key=input(f'回车{msg}   0–9 跳转   s 源码   m 菜单   q 退出  › ').strip().lower()
            if key=='q':return
            if key=='m':
                clear()
                for i in list(range(1,10))+[0]:print(str(i)+'   '+titles[i])
                print('\ns 看源码（按 q 返回）   r 重新运行本页   p 实测回放   l 重连数据库')
                print('o 更换订单号（在线）  x 本机环境 / 版本')
                print('g 进入交互式 gsql（输入 \\q 返回）  f 打开报告 PDF')
                key=input('按数字跳转或回车留在当前页  › ').strip().lower()
                if key=='':continue
                if key=='q':return
            if key=='s':src(n,1 if mode!='实时执行' else order_id);continue
            if key=='o' and not offline:
                val=input('要查的订单号（如 1、2、3） › ').strip()
                if re.fullmatch('[1-9][0-9]{0,8}',val):
                    order_id=int(val);n=1;break
                continue
            if key=='x' and not offline:
                try:
                    print(db("SELECT current_database(),current_user,split_part(substr(version(),2),' build',1) AS version;"))
                    print(run(['docker','port',CONTAINER]))
                except Exception as e:print(str(e)[:100])
                input('回车返回 ')
                continue
            if key=='g':
                if not offline:
                    sp.run(['docker','exec','-it',CONTAINER,'su','-','omm','-c',
                     'gsql -X -d tpch_lab -p 5432 -P pager=off'])
                continue
            if key=='f':
                sp.run(['open',str(REPORT)])
                continue
            if key=='p':offline=True;order_id=1;break
            if key=='l':
                try:prepare();offline=False
                except Exception:offline=True
                break
            if key=='r':break
            if key=='':n=nxt;order_id=1;break
            if key in list('0123456789'):n=int(key);order_id=1;break
if __name__=='__main__':
    try:main()
    except (KeyboardInterrupt,EOFError):print()
