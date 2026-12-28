from pathlib import Path
import os,subprocess,secrets
here = Path(__file__).resolve().parent
os.chdir(here)
driver = here.parents[1] / '验收/程序/驱动/opengauss-jdbc.jar'
subprocess.run(['javac', '-encoding', 'UTF-8', 'AuditJdbc.java'], check=True)

def s(x):
 r=subprocess.run(['../gsql'],input=x.encode(),capture_output=True)
 if r.returncode: print(r.stderr.decode().replace(pwd,'***'));raise RuntimeError('setup or cleanup')
 return r.stdout.decode()
user="tpch_test_"+secrets.token_hex(5)
pwd="Zg!2"+secrets.token_hex(12)
sch='tpch_probe_1227'
s(f"""BEGIN;
CREATE SCHEMA {sch};
CREATE TABLE {sch}.region_copy (LIKE public.region);
ALTER TABLE {sch}.region_copy ADD PRIMARY KEY (r_regionkey);
INSERT INTO {sch}.region_copy SELECT * FROM public.region;
CREATE ROLE {user} LOGIN PASSWORD '{pwd}';
GRANT CONNECT ON DATABASE tpch_lab TO {user};
GRANT USAGE ON SCHEMA {sch} TO {user};
GRANT SELECT,INSERT,DELETE ON TABLE {sch}.region_copy TO {user};
COMMIT;
""")
try:
 subprocess.run(['java','-cp',os.pathsep.join(['.', str(driver)]),'AuditJdbc'],env=dict(os.environ, LAB_USER=user,LAB_JDBC_PASSWORD=pwd),check=True,timeout=45)
finally:
 print(s(f"""BEGIN;
 DROP TABLE {sch}.region_copy;
 REVOKE USAGE ON SCHEMA {sch} FROM {user};
 DROP SCHEMA {sch};
 REVOKE CONNECT ON DATABASE tpch_lab FROM {user};
 DROP ROLE {user};
 COMMIT;
 """))
