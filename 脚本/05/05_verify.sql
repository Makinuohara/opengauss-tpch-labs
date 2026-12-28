BEGIN;
SET LOCAL search_path=lab5,public;
SELECT extent_size AS blocks, forknum, total_blocks AS total,
       used_data_blocks AS used, high_water_mark AS hwm
FROM local_segment_space_info('lab5_data',current_database()::text)
ORDER BY 1,2;
SELECT usage_type,count(*) AS extents FROM pg_stat_segment_extent_usage(
 (SELECT oid::int4 FROM pg_tablespace WHERE spcname='lab5_data'),
 (SELECT oid::int4 FROM pg_database WHERE datname=current_database()),2,0)
GROUP BY usage_type ORDER BY usage_type;
SELECT o_orderdate, count(*) AS rows_on_boundary FROM orders_range
WHERE o_orderdate IN ('2017-12-31','2018-01-01','2019-12-31','2020-01-01')
GROUP BY o_orderdate ORDER BY 1;
SELECT min(o_orderdate),max(o_orderdate),count(*)
FROM orders_range PARTITION(p2018_19);
ROLLBACK;
