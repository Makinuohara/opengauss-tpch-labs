SELECT count(*) AS clerk_orders,
 sum(CASE WHEN o_orderdate BETWEEN DATE '2019-01-01'
  AND DATE '2019-12-31' THEN 1 ELSE 0 END) AS in_year,
 sum(CASE WHEN o_orderdate BETWEEN DATE '2019-01-01'
  AND DATE '2019-12-31' AND o_totalprice BETWEEN 100000
  AND 200000 THEN 1 ELSE 0 END) AS both_filters
FROM orders WHERE o_clerk='Clerk#000000951'
 AND o_orderstatus IS NOT NULL;
WITH v AS (
 SELECT p_partkey,p_size,count(*) AS suppliers
 FROM part JOIN partsupp ON p_partkey=ps_partkey
 GROUP BY p_partkey,p_size)
SELECT min(suppliers),max(suppliers),
 sum(CASE WHEN p_size=20 THEN 1 ELSE 0 END) AS at_20,
 sum(CASE WHEN p_size>20 AND suppliers>2 THEN 1 ELSE 0 END) AS strict,
 sum(CASE WHEN p_size>=20 AND suppliers>=2 THEN 1 ELSE 0 END) AS inclusive
FROM v;
SELECT count(*) AS matched_lines,count(DISTINCT l_orderkey) AS orders
FROM lineitem WHERE l_discount<0.01;
