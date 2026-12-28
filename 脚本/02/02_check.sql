BEGIN;
SET LOCAL work_mem='96MB';
CREATE TEMP TABLE sold AS
SELECT DISTINCT s.s_suppkey AS sk, l.l_partkey AS pk
FROM nation n JOIN customer c ON c.c_nationkey=n.n_nationkey
JOIN orders o ON o.o_custkey=c.c_custkey
JOIN lineitem l ON l.l_orderkey=o.o_orderkey
JOIN supplier s ON s.s_suppkey=l.l_suppkey;
CREATE UNIQUE INDEX sold_key ON sold(sk,pk);
CREATE TEMP TABLE universe AS SELECT DISTINCT pk FROM sold;
ANALYZE sold;
ANALYZE universe;
SELECT count(*) AS pairs, count(DISTINCT sk) AS sellers,
       count(DISTINCT pk) AS parts FROM sold;
SELECT min(n) AS min_types, max(n) AS max_types
FROM (SELECT sk,count(*) AS n FROM sold GROUP BY sk) x;
CREATE TEMP TABLE complete AS
SELECT s_suppkey FROM supplier s WHERE NOT EXISTS (
  SELECT pk FROM universe
  EXCEPT SELECT pk FROM sold WHERE sk=s.s_suppkey);
SELECT count(*) AS all_parts FROM complete;
SELECT count(*) AS missing_some FROM (
  SELECT s_suppkey FROM supplier
  EXCEPT SELECT s_suppkey FROM complete) d;
WITH qty AS (
 SELECT ps_suppkey, max(ps_availqty) AS single_max,
        sum(ps_availqty) AS stock, count(*) AS types
 FROM partsupp GROUP BY ps_suppkey)
SELECT single_max,stock,types,count(*) AS suppliers,
       min(ps_suppkey) AS first_id,max(ps_suppkey) AS last_id
FROM qty GROUP BY single_max,stock,types ORDER BY stock DESC;
SELECT n_name, count(*) AS customers FROM nation JOIN customer
 ON n_nationkey=c_nationkey GROUP BY n_name ORDER BY 2 DESC LIMIT 4;
WITH m AS (SELECT l_orderkey,l_quantity FROM lineitem
JOIN orders ON o_orderkey=l_orderkey JOIN customer ON o_custkey=c_custkey
JOIN nation ON n_nationkey=c_nationkey
WHERE n_name='ALGERIA' AND o_orderdate BETWEEN '2015-01-01' AND '2015-02-02'),
tot AS (SELECT l_orderkey,sum(l_quantity) AS q FROM m GROUP BY l_orderkey)
SELECT count(*) AS orders,min(q),round(avg(q),4),max(q),
       (SELECT count(*) FROM tot WHERE q=(SELECT max(q) FROM tot)) AS ties FROM tot;
SELECT count(*) AS earlier_rows,count(DISTINCT l_orderkey) AS orders FROM lineitem WHERE l_receiptdate<l_commitdate;
WITH ranked AS (SELECT o_orderkey AS id, o_totalprice AS price,
 rank() OVER(ORDER BY o_totalprice DESC) AS pos FROM orders),
ties AS (SELECT min(r) AS first_pos FROM
 (SELECT pos AS r FROM ranked GROUP BY pos HAVING count(*)>1) x)
SELECT id,price,pos FROM ranked,ties
 WHERE pos BETWEEN first_pos-1 AND first_pos+2 ORDER BY pos,id;
ROLLBACK;
