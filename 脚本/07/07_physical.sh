set -eu
umask 077
z=$(mktemp -d /tmp/og57.XXXXXXXX)
echo "$z"
cd "$z"
(printf 'G4!d'; head -c 10 /dev/urandom | od -An -tx1 | tr -d ' \n';echo) >pw
gs_initdb --nodename=probe57 -D "$z/src" --pwfile="$z/pw" --no-locale -E UTF8 >init.log 2>&1 || { tail -15 init.log; exit 2; }
rm pw
cat >>src/postgresql.conf <<EOF
port=56430
listen_addresses='127.0.0.1'
unix_socket_directory='$z'
max_connections=50
max_process_memory=2GB
shared_buffers=128MB
cstore_buffers=16MB
wal_level=hot_standby
max_wal_senders=4
logging_collector=off
EOF
gs_ctl start -D "$z/src" -l "$z/src.log" -t 30 -w >started.log 2>&1 || { tail -8 started.log;tail -10 src.log;exit 3; }
gsql -X -h "$z" -p 56430 -d postgres -At -c 'select version()'
set -eu
cd "$z"
db(){ gsql -X -d postgres -h "$z" -p "$1" -v ON_ERROR_STOP=1 -P pager=off; }
db 56430 <<'SQL'
CREATE TABLE customer_t1(c_customer_sk int PRIMARY KEY, c_customer_id char(5),
                         c_first_name char(6), c_last_name char(8));
INSERT INTO customer_t1(c_customer_sk,c_customer_id,c_first_name)
VALUES (3769,'hello',DEFAULT),(6885,'maps','Joes'),(4321,'tpcds','Lily'),(9527,'world','James');
CREATE TABLE customer_t2 AS SELECT * FROM customer_t1 WHERE c_customer_sk<>4321;
CREATE USER lucy WITH PASSWORD DISABLE;
CREATE TABLE lucy.mytable(firstcol int);
ALTER TABLE lucy.mytable OWNER TO lucy;
INSERT INTO lucy.mytable VALUES (100);
SQL
summary(){ db "$1" <<'SQL'
SELECT current_setting('port') AS port,
 (SELECT count(*) FROM customer_t1) AS n1,
 (SELECT count(*) FROM customer_t2) AS n2,
 (SELECT sum(c_customer_sk) FROM customer_t1) AS key_sum,
 (SELECT firstcol FROM lucy.mytable) AS value,
 (SELECT tableowner FROM pg_tables WHERE schemaname='lucy' AND tablename='mytable') AS owner;
SELECT c_customer_sk,c_customer_id,c_first_name FROM customer_t1 ORDER BY 1;
SQL
}
summary 56430
set -eu
cd "$z"
mkdir -p "$z/backup"
timeout 50 gs_basebackup -h 127.0.0.1 -D "$z/backup" -p 56430 -X stream -c fast -w
db 56430 <<'SQL'
INSERT INTO customer_t1 VALUES(9999,'after',NULL,NULL);
UPDATE lucy.mytable SET firstcol=101;
SQL
summary 56430
gs_ctl stop -D "$z/src" -m fast -w >stop.log
cp -a "$z/backup" "$z/recovered"
chmod 700 "$z/recovered"
echo 'port=56440' >> "$z/recovered/postgresql.conf"
gs_ctl start -D "$z/recovered" -l "$z/recovered.log" -t 40 -w >rs.log 2>&1 || { tail -8 rs.log;tail -8 recovered.log;exit 4; }
summary 56440
db 56440 <<'SQL'
SELECT count(*) AS post_backup_rows FROM customer_t1 WHERE c_customer_sk=9999;
SELECT count(*) AS pk_count FROM pg_constraint WHERE conrelid='customer_t1'::regclass AND contype='p';
SQL
gs_ctl stop -D "$z/recovered" -m fast -w >rsstop.log
