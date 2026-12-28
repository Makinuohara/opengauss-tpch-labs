from pathlib import Path
import secrets,subprocess
password='Az!3'+secrets.token_hex(10)
here = Path(__file__).resolve().parent
s=(here / '05_role.sql').read_text().replace('ROLE_PASSWORD',password)
r=subprocess.run([str(here.parent / 'gsql')],input=s,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
print(r.stdout.replace(password,'[redacted]'))
raise SystemExit(r.returncode)
