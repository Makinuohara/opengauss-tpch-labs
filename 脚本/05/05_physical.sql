\set ON_ERROR_STOP on
\pset pager off
SELECT version();
CREATE SCHEMA lab5;
SET search_path TO lab5, public;

\echo LAB5_TABLESPACE
CREATE TABLESPACE lab5_data RELATIVE LOCATION 'course_lab57/lab5_data';
CREATE TABLESPACE lab5_index RELATIVE LOCATION 'course_lab57/lab5_index';
CREATE TABLESPACE lab5_temp RELATIVE LOCATION 'course_lab57/lab5_temp';
CREATE ROLE lab5_writer NOLOGIN PASSWORD DISABLE;
GRANT USAGE, CREATE ON SCHEMA lab5 TO lab5_writer;
GRANT CREATE ON TABLESPACE lab5_temp TO lab5_writer;
SELECT has_tablespace_privilege('lab5_writer','lab5_temp','CREATE') AS role_can_create;
CREATE TABLE granted_placement (id integer) TABLESPACE lab5_temp;
INSERT INTO granted_placement VALUES (1);
SET default_tablespace='lab5_data';
CREATE TABLE default_placement (id integer);
INSERT INTO default_placement VALUES (1);
RESET default_tablespace;
\db
SELECT c.relname,t.spcname,pg_relation_filepath(c.oid)
FROM pg_class c JOIN pg_tablespace t ON c.reltablespace=t.oid
WHERE c.oid IN ('granted_placement'::regclass,'default_placement'::regclass)
ORDER BY c.relname;
ALTER TABLESPACE lab5_temp RENAME TO lab5_temp_renamed;
SELECT pg_tablespace_size('lab5_temp_renamed') AS allocated_bytes;
\echo EXPECTED_NONEMPTY_TABLESPACE_ERROR
\set ON_ERROR_STOP off
DROP TABLESPACE lab5_temp_renamed;
\set ON_ERROR_STOP on
SELECT count(*) AS tablespace_still_present FROM pg_tablespace WHERE spcname='lab5_temp_renamed';
DROP TABLE granted_placement;
REVOKE CREATE ON TABLESPACE lab5_temp_renamed FROM lab5_writer;
DROP TABLESPACE lab5_temp_renamed;
REVOKE USAGE, CREATE ON SCHEMA lab5 FROM lab5_writer;
DROP ROLE lab5_writer;
SELECT count(*) AS tablespace_after_clean_drop FROM pg_tablespace WHERE spcname='lab5_temp_renamed';

\echo LAB5_RANGE_PARTITION
CREATE TABLE orders_range (LIKE public.orders)
TABLESPACE lab5_data
PARTITION BY RANGE(o_orderdate) (
  PARTITION before2018 VALUES LESS THAN (DATE '2018-01-01'),
  PARTITION p2018_19 VALUES LESS THAN (DATE '2020-01-01') TABLESPACE lab5_index,
  PARTITION p2020_21 VALUES LESS THAN (DATE '2022-01-01'),
  PARTITION future VALUES LESS THAN (MAXVALUE)
);
INSERT INTO orders_range SELECT * FROM public.orders;
SELECT count(*) AS source_rows FROM public.orders;
SELECT count(*) AS range_rows FROM orders_range;
SELECT 'before2018' AS partition_name,count(*) FROM orders_range PARTITION(before2018)
UNION ALL SELECT 'p2018_19', count(*) FROM orders_range PARTITION(p2018_19)
UNION ALL SELECT 'p2020_21', count(*) FROM orders_range PARTITION(p2020_21)
UNION ALL SELECT 'future', count(*) FROM orders_range PARTITION(future);
SELECT count(*) AS for_2019_05_01 FROM orders_range PARTITION FOR(DATE '2019-05-01');
ALTER TABLE orders_range DROP PARTITION future;
ALTER TABLE orders_range ADD PARTITION p_future VALUES LESS THAN(MAXVALUE);
ALTER TABLE orders_range RENAME PARTITION p2020_21 TO recent;
ALTER TABLE orders_range MOVE PARTITION before2018 TABLESPACE lab5_index;
SELECT p.relname,p.boundaries,coalesce(t.spcname,'pg_default') AS tablespace
FROM pg_partition p LEFT JOIN pg_tablespace t ON p.reltablespace=t.oid
WHERE p.parentid='orders_range'::regclass AND p.parttype='p' ORDER BY p.oid;
ANALYZE orders_range;
EXPLAIN (ANALYZE, TIMING OFF)
SELECT count(*) FROM orders_range WHERE o_orderdate>=DATE '2019-01-01' AND o_orderdate<DATE '2020-01-01';

\echo LAB5_START_END_AND_INTERVAL
CREATE TABLE orders_start_end (LIKE public.orders)
PARTITION BY RANGE(o_orderkey) (
  PARTITION order_range START(1) END(1200001) EVERY(300000)
);
INSERT INTO orders_start_end SELECT * FROM public.orders;
SELECT count(*) AS start_end_rows FROM orders_start_end;
SELECT relname,boundaries FROM pg_partition
WHERE parentid='orders_start_end'::regclass AND parttype='p' ORDER BY oid;

CREATE TABLE orders_interval (LIKE public.orders)
PARTITION BY RANGE(o_orderdate) INTERVAL('1 month') STORE IN (lab5_data,lab5_index) (
  PARTITION before_aug VALUES LESS THAN (DATE '2021-08-01')
);
SELECT count(*) AS interval_parts_before FROM pg_partition
WHERE parentid='orders_interval'::regclass AND parttype='p';
INSERT INTO orders_interval SELECT * FROM public.orders
WHERE o_orderdate>=DATE '2021-08-01';
SELECT count(*) AS interval_rows FROM orders_interval;
SELECT p.relname,p.boundaries,coalesce(t.spcname,'pg_default') AS tablespace
FROM pg_partition p LEFT JOIN pg_tablespace t ON p.reltablespace=t.oid
WHERE p.parentid='orders_interval'::regclass AND p.parttype='p' ORDER BY p.oid;

\echo LAB5_EXCHANGE
CREATE TABLE incoming_orders (LIKE public.orders) TABLESPACE lab5_index;
INSERT INTO incoming_orders SELECT * FROM public.orders WHERE o_orderdate=DATE '2019-01-01';
CREATE TABLE orders_exchange (LIKE public.orders) TABLESPACE lab5_data
PARTITION BY RANGE(o_orderdate) (
  PARTITION older VALUES LESS THAN(DATE '2019-01-01'),
  PARTITION batch VALUES LESS THAN(DATE '2019-01-02'),
  PARTITION rest VALUES LESS THAN(MAXVALUE)
);
SELECT (SELECT count(*) FROM incoming_orders) AS staging_before,
       (SELECT count(*) FROM orders_exchange PARTITION(batch)) AS partition_before;
ALTER TABLE orders_exchange EXCHANGE PARTITION (batch) WITH TABLE incoming_orders WITH VALIDATION;
SELECT (SELECT count(*) FROM incoming_orders) AS staging_after,
       (SELECT count(*) FROM orders_exchange PARTITION(batch)) AS partition_after;
ANALYZE incoming_orders;
ANALYZE orders_exchange;

\echo LAB5_ORDINARY_INDEX
CREATE TABLE orders_copy (LIKE public.orders) TABLESPACE lab5_data;
INSERT INTO orders_copy SELECT * FROM public.orders;
CREATE INDEX oc_total_idx ON orders_copy(o_totalprice) TABLESPACE lab5_index;
CREATE INDEX oc_status_total_idx ON orders_copy(o_orderstatus,o_totalprice);
CREATE INDEX oc_open_idx ON orders_copy(o_orderstatus) WHERE o_orderstatus='O';
CREATE INDEX oc_clerk_expr_idx ON orders_copy(reverse(rtrim(o_clerk)) varchar_pattern_ops);
SELECT indexname,indexdef FROM pg_indexes WHERE schemaname='lab5' AND tablename='orders_copy' ORDER BY indexname;
ANALYZE orders_copy;
SELECT count(*) AS clerk_suffix_8 FROM orders_copy WHERE reverse(rtrim(o_clerk)) LIKE '8%';
SELECT count(*) AS suffix_results_difference FROM (
  (SELECT o_orderkey FROM orders_copy WHERE reverse(rtrim(o_clerk)) LIKE '8%'
   EXCEPT SELECT o_orderkey FROM orders_copy WHERE rtrim(o_clerk) LIKE '%8')
  UNION ALL
  (SELECT o_orderkey FROM orders_copy WHERE rtrim(o_clerk) LIKE '%8'
   EXCEPT SELECT o_orderkey FROM orders_copy WHERE reverse(rtrim(o_clerk)) LIKE '8%')
) AS differences;
ALTER INDEX oc_status_total_idx RENAME TO oc_status_price_idx;
DROP INDEX oc_clerk_expr_idx;
SELECT indexname FROM pg_indexes WHERE schemaname='lab5' AND tablename='orders_copy' ORDER BY indexname;

\echo LAB5_PARTITIONED_INDEX
CREATE INDEX range_customer_global ON orders_range(o_custkey) GLOBAL TABLESPACE lab5_index;
CREATE INDEX range_price_local ON orders_range(o_totalprice) LOCAL TABLESPACE lab5_index;
CREATE INDEX range_priority_local ON orders_range(o_shippriority) LOCAL (
  PARTITION idx_before, PARTITION idx_18_19,
  PARTITION idx_recent TABLESPACE lab5_data, PARTITION idx_future TABLESPACE lab5_data
) TABLESPACE lab5_index;
SELECT c.relname,c.relkind,c.relfilenode,count(p.oid) AS attached_index_partitions
FROM pg_class c LEFT JOIN pg_partition p ON p.parentid=c.oid AND p.parttype='x'
WHERE c.oid IN ('range_customer_global'::regclass,'range_price_local'::regclass,'range_priority_local'::regclass)
GROUP BY c.relname,c.relkind,c.relfilenode ORDER BY c.relname;
ALTER INDEX range_priority_local MOVE PARTITION idx_before TABLESPACE lab5_data;
ALTER INDEX range_priority_local RENAME PARTITION idx_18_19 TO idx_mid;
SELECT p.relname,t.spcname,pg_partition_filepath(p.oid)
FROM pg_partition p LEFT JOIN pg_tablespace t ON p.reltablespace=t.oid
WHERE p.parentid='range_priority_local'::regclass ORDER BY p.oid;
DROP INDEX range_price_local;
SELECT indexname FROM pg_indexes WHERE schemaname='lab5' AND tablename='orders_range' ORDER BY indexname;

\echo LAB5_SEGMENT_PAGE
CREATE TABLE orders_segment (LIKE public.orders) WITH (segment=on) TABLESPACE lab5_data;
INSERT INTO orders_segment SELECT * FROM public.orders;
SELECT count(*) AS segment_rows FROM orders_segment;
SELECT relname,reloptions,pg_relation_size(oid) AS bytes,pg_relation_filepath(oid) AS path
FROM pg_class WHERE oid IN ('orders_copy'::regclass,'orders_segment'::regclass) ORDER BY relname;
SELECT * FROM local_segment_space_info('lab5_data',current_database()::text);
SELECT usage_type,count(*) AS extents FROM pg_stat_segment_extent_usage(
 (SELECT oid::int4 FROM pg_tablespace WHERE spcname='lab5_data'),
 (SELECT oid::int4 FROM pg_database WHERE datname=current_database()),2,0)
GROUP BY usage_type ORDER BY usage_type;
\echo LAB5_DONE
