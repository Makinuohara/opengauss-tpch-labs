\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path=lab5,public;
SELECT count(*) AS all_orders,
  (SELECT count(*) FROM orders_range PARTITION(p2018_19)) AS by_name,
  (SELECT count(*) FROM orders_range PARTITION FOR(DATE '2019-05-01')) AS by_key
FROM orders_range;
SELECT count(*) AS symmetric_difference FROM (
  (SELECT * FROM orders_range EXCEPT ALL SELECT * FROM public.orders)
  UNION ALL
  (SELECT * FROM public.orders EXCEPT ALL SELECT * FROM orders_range)
) q;
SELECT (SELECT count(*) FROM orders_exchange PARTITION(batch)) batch_rows,
(SELECT count(*) FROM orders_exchange PARTITION(batch)
WHERE o_orderdate <> DATE '2019-01-01') AS outside,
(SELECT count(*) FROM incoming_orders) AS staging;
CREATE INDEX oc_probe8 ON orders_copy(reverse(rtrim(o_clerk)) varchar_pattern_ops);
SELECT count(*) AS rows,
sum(CASE WHEN o_totalprice>10000 THEN 1 ELSE 0 END) price_gt,
sum(CASE WHEN o_orderstatus='O' AND o_totalprice<10000 THEN 1 ELSE 0 END) both_match,
sum(CASE WHEN o_orderstatus='O' THEN 1 ELSE 0 END) status_o,
sum(CASE WHEN reverse(rtrim(o_clerk)) LIKE '8%' THEN 1 ELSE 0 END) suffix8
FROM orders_copy;
EXPLAIN (COSTS OFF) SELECT * FROM orders_copy WHERE o_totalprice>10000;
EXPLAIN (COSTS OFF) SELECT * FROM orders_copy WHERE o_orderstatus='O' AND o_totalprice<10000;
EXPLAIN (COSTS OFF) SELECT * FROM orders_copy WHERE o_orderstatus='O';
EXPLAIN (COSTS OFF) SELECT * FROM orders_copy WHERE reverse(rtrim(o_clerk)) LIKE '8%';
SELECT current_setting('block_size') AS bytes_per_block,
pg_relation_size('lab5.orders_segment') AS logical_bytes;
SELECT extent_size,count(*) AS extents,sum(extent_size::bigint) AS blocks,
min(special_data::bigint) AS first_id,max(special_data::bigint) AS last_id
FROM (
SELECT * FROM pg_stat_segment_extent_usage(
 (SELECT oid::int4 FROM pg_tablespace WHERE spcname='lab5_data'),
 (SELECT oid::int4 FROM pg_database WHERE datname=current_database()),2,0)
UNION ALL
SELECT * FROM pg_stat_segment_extent_usage(
 (SELECT oid::int4 FROM pg_tablespace WHERE spcname='lab5_data'),
 (SELECT oid::int4 FROM pg_database WHERE datname=current_database()),3,0)
) e WHERE usage_type='Data extent' AND ower_location=(SELECT relfilenode FROM pg_class WHERE oid='lab5.orders_segment'::regclass)
GROUP BY 1 ORDER BY 1;
ROLLBACK;
