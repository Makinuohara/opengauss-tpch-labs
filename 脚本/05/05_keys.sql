\set ON_ERROR_STOP on
BEGIN;
CREATE SCHEMA key_review57;
SET LOCAL search_path=key_review57,public;
CREATE TABLE t_range (LIKE public.orders,PRIMARY KEY(o_orderkey)) PARTITION BY RANGE(o_orderdate) (
 PARTITION p0 VALUES LESS THAN (DATE '2018-01-01'),
 PARTITION p1 VALUES LESS THAN (DATE '2020-01-01') TABLESPACE lab5_index,
 PARTITION p2 VALUES LESS THAN (DATE '2022-01-01'),
 PARTITION p3 VALUES LESS THAN (MAXVALUE));
CREATE TABLE t_step (LIKE public.orders,PRIMARY KEY(o_orderkey))
 PARTITION BY RANGE(o_orderkey) (PARTITION s START(1) END(1200001) EVERY(300000));
CREATE TABLE t_month (LIKE public.orders,PRIMARY KEY(o_orderkey))
 PARTITION BY RANGE(o_orderdate) INTERVAL('1 month') STORE IN (lab5_data,lab5_index)
 (PARTITION b VALUES LESS THAN (DATE '2021-08-01'));
CREATE TABLE t_copy (LIKE public.orders,PRIMARY KEY(o_orderkey)) TABLESPACE lab5_data;
CREATE TABLE t_segment (LIKE public.orders,PRIMARY KEY(o_orderkey))
 WITH (segment=on) TABLESPACE lab5_data;
INSERT INTO t_range SELECT * FROM public.orders;
INSERT INTO t_step SELECT * FROM public.orders;
INSERT INTO t_month SELECT * FROM public.orders WHERE o_orderdate>=DATE '2021-08-01';
INSERT INTO t_copy SELECT * FROM public.orders;
INSERT INTO t_segment SELECT * FROM public.orders;
SELECT c.relname AS copy, p.conname AS pk, i.indisvalid AS valid
FROM pg_class c JOIN pg_constraint p ON c.oid=p.conrelid
JOIN pg_index i ON p.conindid=i.indexrelid
WHERE c.relnamespace=(SELECT oid FROM pg_namespace WHERE nspname='key_review57')
AND p.contype='p' ORDER BY 1;
SELECT count(*) AS rows, count(distinct o_orderkey) AS keys FROM t_range;
SAVEPOINT before_dup;
\set ON_ERROR_STOP off
INSERT INTO t_range SELECT * FROM public.orders WHERE o_orderkey=1;
ROLLBACK TO before_dup;
\set ON_ERROR_STOP on
SELECT count(*) AS after_dup FROM t_range WHERE o_orderkey=1;
ROLLBACK;
