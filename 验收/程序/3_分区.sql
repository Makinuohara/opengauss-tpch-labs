EXPLAIN (COSTS OFF)
SELECT count(*) FROM lab5.orders_range
WHERE o_orderdate >= DATE '2019-01-01' AND o_orderdate < DATE '2020-01-01';
SELECT (SELECT count(*) FROM lab5.orders_range) AS all_orders,
       (SELECT count(*) FROM lab5.orders_range PARTITION(p2018_19)) AS in_partition,
       count(*) AS in_2019
FROM lab5.orders_range
WHERE o_orderdate >= DATE '2019-01-01' AND o_orderdate < DATE '2020-01-01';
