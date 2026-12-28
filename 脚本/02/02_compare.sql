BEGIN;
CREATE TEMP VIEW q02a AS SELECT DISTINCT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
CREATE TEMP VIEW q02b AS SELECT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
CREATE TEMP VIEW q05a AS SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
CREATE TEMP VIEW q05b AS SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION ALL
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
CREATE TEMP VIEW q06a AS SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
CREATE TEMP VIEW q06b AS SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT ALL
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
CREATE TEMP VIEW q06c AS SELECT s_suppkey,s_name,s_acctbal FROM supplier
WHERE s_acctbal=(SELECT max(s_acctbal) FROM supplier) ORDER BY s_suppkey;
CREATE TEMP VIEW q14a AS SELECT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
WHERE o_orderkey IN (SELECT l_orderkey FROM lineitem WHERE l_discount<0.01)
ORDER BY o_orderkey;
CREATE TEMP VIEW q14b AS SELECT DISTINCT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
JOIN lineitem ON o_orderkey=l_orderkey WHERE l_discount<0.01 ORDER BY o_orderkey;
CREATE TEMP VIEW q19 AS SELECT p_partkey,p_size,supplier_count FROM part JOIN (
 SELECT ps_partkey,count(*) AS supplier_count FROM partsupp
 GROUP BY ps_partkey HAVING count(*)>2
) AS multi ON ps_partkey=p_partkey WHERE p_size>20 ORDER BY p_partkey;
CREATE TEMP VIEW q20 AS WITH multi AS (
 SELECT ps_partkey,count(*) AS supplier_count FROM partsupp
 GROUP BY ps_partkey HAVING count(*)>2
)
SELECT p_partkey,p_size,supplier_count FROM part JOIN multi ON ps_partkey=p_partkey
WHERE p_size>20 ORDER BY p_partkey;
SELECT 'q02a/q02b' AS pair,
(SELECT count(*) FROM (SELECT * FROM q02a EXCEPT ALL SELECT * FROM q02b) x) a_only,
(SELECT count(*) FROM (SELECT * FROM q02b EXCEPT ALL SELECT * FROM q02a) y) b_only UNION ALL
SELECT 'q05a/q05b' AS pair,
(SELECT count(*) FROM (SELECT * FROM q05a EXCEPT ALL SELECT * FROM q05b) x) a_only,
(SELECT count(*) FROM (SELECT * FROM q05b EXCEPT ALL SELECT * FROM q05a) y) b_only UNION ALL
SELECT 'q06a/q06b' AS pair,
(SELECT count(*) FROM (SELECT * FROM q06a EXCEPT ALL SELECT * FROM q06b) x) a_only,
(SELECT count(*) FROM (SELECT * FROM q06b EXCEPT ALL SELECT * FROM q06a) y) b_only UNION ALL
SELECT 'q06a/q06c' AS pair,
(SELECT count(*) FROM (SELECT * FROM q06a EXCEPT ALL SELECT * FROM q06c) x) a_only,
(SELECT count(*) FROM (SELECT * FROM q06c EXCEPT ALL SELECT * FROM q06a) y) b_only UNION ALL
SELECT 'q14a/q14b' AS pair,
(SELECT count(*) FROM (SELECT * FROM q14a EXCEPT ALL SELECT * FROM q14b) x) a_only,
(SELECT count(*) FROM (SELECT * FROM q14b EXCEPT ALL SELECT * FROM q14a) y) b_only UNION ALL
SELECT 'q19/q20' AS pair,
(SELECT count(*) FROM (SELECT * FROM q19 EXCEPT ALL SELECT * FROM q20) x) a_only,
(SELECT count(*) FROM (SELECT * FROM q20 EXCEPT ALL SELECT * FROM q19) y) b_only;

WITH m AS (SELECT l_orderkey,l_quantity,l_shipdate,o_orderdate FROM lineitem
JOIN orders ON o_orderkey=l_orderkey JOIN customer ON o_custkey=c_custkey
JOIN nation ON n_nationkey=c_nationkey
WHERE n_name='ALGERIA' AND o_orderdate BETWEEN '2015-01-01' AND '2015-02-02'),
tot AS (SELECT l_orderkey,sum(l_quantity) AS q,o_orderdate,
min(l_shipdate) AS first_ship,max(l_shipdate) AS last_ship FROM m GROUP BY l_orderkey,o_orderdate)
SELECT * FROM tot WHERE q=(SELECT max(q) FROM tot) ORDER BY 1;
ROLLBACK;
