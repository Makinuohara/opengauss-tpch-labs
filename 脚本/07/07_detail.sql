\set ON_ERROR_STOP on
CREATE TEMP TABLE ps_detail AS SELECT * FROM public.partsupp;
ALTER TABLE ps_detail ADD PRIMARY KEY(ps_partkey,ps_suppkey);
ALTER TABLE ps_detail ADD CHECK(ps_availqty>=0);
CREATE TEMP VIEW low20 AS SELECT ps_partkey,ps_suppkey,ps_availqty FROM ps_detail WHERE ps_availqty<20;
CREATE TEMP VIEW low7 AS SELECT ps_partkey,ps_suppkey,ps_availqty FROM low20 WHERE ps_availqty<7;
SELECT * FROM low20 ORDER BY 1,2 LIMIT 4;
\set ON_ERROR_STOP off
UPDATE ps_detail SET ps_availqty=ps_availqty-15 WHERE ps_availqty<20;
\set ON_ERROR_STOP on
SELECT * FROM low20 ORDER BY 1,2 LIMIT 4;
BEGIN;
SELECT ps_partkey,ps_suppkey,ps_supplycost FROM ps_detail WHERE ps_partkey BETWEEN 2020 AND 2022 ORDER BY 1,2;
UPDATE ps_detail SET ps_supplycost=200 WHERE ps_partkey BETWEEN 2020 AND 2022;
SELECT ps_partkey,ps_suppkey,ps_supplycost FROM ps_detail WHERE ps_partkey BETWEEN 2020 AND 2022 ORDER BY 1,2;
ROLLBACK;
BEGIN;
SELECT * FROM low7 WHERE ps_partkey=2022 ORDER BY 2;
INSERT INTO ps_detail VALUES (2022,2022,6,0,'test row');
SELECT * FROM low7 WHERE ps_partkey=2022 ORDER BY 2;
DELETE FROM ps_detail WHERE ps_partkey=2022 AND ps_suppkey=2022;
SELECT * FROM low7 WHERE ps_partkey=2022 ORDER BY 2;
COMMIT;
BEGIN;
INSERT INTO ps_detail VALUES (999999,999999,7,0,'test row');
SELECT * FROM ps_detail WHERE ps_partkey=999999;
\set ON_ERROR_STOP off
UPDATE ps_detail SET ps_availqty=ps_availqty-8 WHERE ps_availqty<10;
SELECT count(*) FROM ps_detail;
ROLLBACK;
\set ON_ERROR_STOP on
SELECT count(*) AS inserted_rows FROM ps_detail WHERE ps_partkey=999999;
SELECT count(*) AS diff FROM (
(SELECT * FROM ps_detail EXCEPT ALL SELECT * FROM public.partsupp)
UNION ALL
(SELECT * FROM public.partsupp EXCEPT ALL SELECT * FROM ps_detail)) q;
SELECT name,setting,unit FROM pg_settings WHERE name IN('deadlock_timeout','lockwait_timeout','update_lockwait_timeout','max_locks_per_transaction','partition_lock_upgrade_timeout') ORDER BY 1;
