\set ON_ERROR_STOP on
\di+ lab5.oc_total_idx
SELECT relname FROM pg_class WHERE relkind='i' AND relnamespace=(SELECT oid FROM pg_namespace WHERE nspname='lab5') ORDER BY 1;
BEGIN;
CREATE SCHEMA check_del57;
SET LOCAL search_path=check_del57,public;
CREATE TABLE ord (LIKE public.orders) PARTITION BY RANGE(o_orderdate) (
 PARTITION early VALUES LESS THAN (DATE '2018-01-01'),
 PARTITION later VALUES LESS THAN (MAXVALUE));
INSERT INTO ord SELECT * FROM public.orders WHERE o_orderdate=DATE '2018-01-01';
CREATE INDEX test_global ON ord(o_custkey) GLOBAL;
CREATE INDEX test_local ON ord(o_totalprice) LOCAL;
SELECT indexname FROM pg_indexes WHERE schemaname='check_del57' ORDER BY 1;
DROP INDEX test_global;
DROP INDEX test_local;
SELECT count(*) AS remaining_indexes FROM pg_indexes WHERE schemaname='check_del57';
SELECT count(*) AS remaining_rows FROM ord;
ROLLBACK;
