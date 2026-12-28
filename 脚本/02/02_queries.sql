\set ON_ERROR_STOP on
\pset pager off
\timing off
SET query_dop=1;
SET work_mem='64MB';

\echo Q01
CREATE TEMP VIEW q01 AS
SELECT o_orderkey, o_custkey, o_orderstatus, o_totalprice, o_orderdate AS o_date,
       o_orderpriority, o_shippriority
FROM orders
WHERE o_clerk='Clerk#000000951' AND o_totalprice BETWEEN 0 AND 10000000
  AND o_orderdate BETWEEN DATE '2015-01-01' AND DATE '2021-12-30'
  AND o_orderstatus IS NOT NULL
ORDER BY o_orderpriority ASC, o_shippriority DESC, o_orderkey;
SELECT 'Q01' AS question,count(*) AS result_rows FROM q01;
SELECT o_orderkey, o_custkey, o_orderstatus, o_totalprice, o_orderdate AS o_date,
       o_orderpriority, o_shippriority
FROM orders
WHERE o_clerk='Clerk#000000951' AND o_totalprice BETWEEN 0 AND 10000000
  AND o_orderdate BETWEEN DATE '2015-01-01' AND DATE '2021-12-30'
  AND o_orderstatus IS NOT NULL
ORDER BY o_orderpriority ASC, o_shippriority DESC, o_orderkey
LIMIT 4;

\echo Q02a
CREATE TEMP VIEW q02a AS
SELECT DISTINCT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
SELECT 'Q02a' AS question,count(*) AS result_rows FROM q02a;
SELECT DISTINCT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey
LIMIT 4;

\echo Q02b
CREATE TEMP VIEW q02b AS
SELECT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
SELECT 'Q02b' AS question,count(*) AS result_rows FROM q02b;
SELECT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey
LIMIT 4;

\echo Q03
CREATE TEMP VIEW q03 AS
SELECT c_custkey,c_name,c_phone,c_mktsegment FROM customer
WHERE (c_phone LIKE '10%' OR c_mktsegment LIKE '%BUILDING%')
  AND rtrim(c_phone) NOT LIKE '%8' ORDER BY c_custkey;
SELECT 'Q03' AS question,count(*) AS result_rows FROM q03;
SELECT c_custkey,c_name,c_phone,c_mktsegment FROM customer
WHERE (c_phone LIKE '10%' OR c_mktsegment LIKE '%BUILDING%')
  AND rtrim(c_phone) NOT LIKE '%8' ORDER BY c_custkey
LIMIT 4;

\echo Q04
CREATE TEMP VIEW q04 AS
SELECT c_name FROM customer WHERE char_length(c_custkey::text)=2
  AND char_length(c_address)>=18 ORDER BY c_custkey;
SELECT 'Q04' AS question,count(*) AS result_rows FROM q04;
SELECT c_name FROM customer WHERE char_length(c_custkey::text)=2
  AND char_length(c_address)>=18 ORDER BY c_custkey
LIMIT 4;

\echo Q05a
CREATE TEMP VIEW q05a AS
SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
SELECT 'Q05a' AS question,count(*) AS result_rows FROM q05a;
SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey
LIMIT 4;

\echo Q05b
CREATE TEMP VIEW q05b AS
SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION ALL
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
SELECT 'Q05b' AS question,count(*) AS result_rows FROM q05b;
SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION ALL
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey
LIMIT 4;

\echo Q06a
CREATE TEMP VIEW q06a AS
SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
SELECT 'Q06a' AS question,count(*) AS result_rows FROM q06a;
SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey
LIMIT 4;

\echo Q06b
CREATE TEMP VIEW q06b AS
SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT ALL
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
SELECT 'Q06b' AS question,count(*) AS result_rows FROM q06b;
SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT ALL
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey
LIMIT 4;

\echo Q06c
CREATE TEMP VIEW q06c AS
SELECT s_suppkey,s_name,s_acctbal FROM supplier
WHERE s_acctbal=(SELECT max(s_acctbal) FROM supplier) ORDER BY s_suppkey;
SELECT 'Q06c' AS question,count(*) AS result_rows FROM q06c;
SELECT s_suppkey,s_name,s_acctbal FROM supplier
WHERE s_acctbal=(SELECT max(s_acctbal) FROM supplier) ORDER BY s_suppkey
LIMIT 4;

\echo Q07
CREATE TEMP VIEW q07 AS
SELECT r.*, n.* FROM region r, nation n ORDER BY r_regionkey,n_nationkey;
SELECT 'Q07' AS question,count(*) AS result_rows FROM q07;
SELECT r.*, n.* FROM region r, nation n ORDER BY r_regionkey,n_nationkey
LIMIT 4;

\echo Q08
CREATE TEMP VIEW q08 AS
SELECT o_orderkey,o_totalprice,o_orderdate,s_name,s_address,s_phone
FROM lineitem l JOIN orders o ON l.l_orderkey=o.o_orderkey
JOIN supplier s ON l.l_suppkey=s.s_suppkey
WHERE l.l_receiptdate<l.l_commitdate ORDER BY l.l_orderkey,l.l_linenumber;
SELECT 'Q08' AS question,count(*) AS result_rows FROM q08;
SELECT o_orderkey,o_totalprice,o_orderdate,s_name,s_address,s_phone
FROM lineitem l JOIN orders o ON l.l_orderkey=o.o_orderkey
JOIN supplier s ON l.l_suppkey=s.s_suppkey
WHERE l.l_receiptdate<l.l_commitdate ORDER BY l.l_orderkey,l.l_linenumber
LIMIT 4;

\echo Q09
CREATE TEMP VIEW q09 AS
SELECT ps_availqty,ps_supplycost,s_name,s_phone
FROM (SELECT ps_partkey AS p_partkey,ps_suppkey AS s_suppkey,
             ps_availqty,ps_supplycost FROM partsupp) ps
NATURAL JOIN part NATURAL JOIN supplier
WHERE p_brand='Brand#13' ORDER BY p_partkey,s_suppkey;
SELECT 'Q09' AS question,count(*) AS result_rows FROM q09;
SELECT ps_availqty,ps_supplycost,s_name,s_phone
FROM (SELECT ps_partkey AS p_partkey,ps_suppkey AS s_suppkey,
             ps_availqty,ps_supplycost FROM partsupp) ps
NATURAL JOIN part NATURAL JOIN supplier
WHERE p_brand='Brand#13' ORDER BY p_partkey,s_suppkey
LIMIT 4;

\echo Q10
CREATE TEMP VIEW q10 AS
SELECT l.l_orderkey,l.l_linenumber,l.l_partkey,l.l_discount
FROM lineitem AS l CROSS JOIN lineitem AS base
WHERE base.l_orderkey=1 AND base.l_linenumber=1 AND l.l_discount>base.l_discount
ORDER BY l.l_discount DESC,l.l_orderkey,l.l_linenumber;
SELECT 'Q10' AS question,count(*) AS result_rows FROM q10;
SELECT l.l_orderkey,l.l_linenumber,l.l_partkey,l.l_discount
FROM lineitem AS l CROSS JOIN lineitem AS base
WHERE base.l_orderkey=1 AND base.l_linenumber=1 AND l.l_discount>base.l_discount
ORDER BY l.l_discount DESC,l.l_orderkey,l.l_linenumber
LIMIT 4;

\echo Q11a
CREATE TEMP VIEW q11a AS
WITH matched AS (
 SELECT l_orderkey,l_linenumber,l_quantity,l_shipdate,o_orderdate
 FROM lineitem JOIN orders ON l_orderkey=o_orderkey
 JOIN customer ON o_custkey=c_custkey JOIN nation ON c_nationkey=n_nationkey
 WHERE n_name='ALGERIA' AND o_orderdate BETWEEN DATE '2015-01-01' AND DATE '2015-02-02'
)
SELECT count(*) AS matched_lines,max(l_quantity),min(l_quantity),
       round(avg(l_quantity),4) AS avg_quantity FROM matched;
SELECT 'Q11a' AS question,count(*) AS result_rows FROM q11a;
WITH matched AS (
 SELECT l_orderkey,l_linenumber,l_quantity,l_shipdate,o_orderdate
 FROM lineitem JOIN orders ON l_orderkey=o_orderkey
 JOIN customer ON o_custkey=c_custkey JOIN nation ON c_nationkey=n_nationkey
 WHERE n_name='ALGERIA' AND o_orderdate BETWEEN DATE '2015-01-01' AND DATE '2015-02-02'
)
SELECT count(*) AS matched_lines,max(l_quantity),min(l_quantity),
       round(avg(l_quantity),4) AS avg_quantity FROM matched
LIMIT 4;

\echo Q11b
CREATE TEMP VIEW q11b AS
WITH matched AS (
 SELECT l_orderkey,l_linenumber,l_quantity,l_shipdate,o_orderdate
 FROM lineitem JOIN orders ON l_orderkey=o_orderkey
 JOIN customer ON o_custkey=c_custkey JOIN nation ON c_nationkey=n_nationkey
 WHERE n_name='ALGERIA' AND o_orderdate BETWEEN DATE '2015-01-01' AND DATE '2015-02-02'
)
SELECT l_orderkey,l_linenumber,l_shipdate,o_orderdate,l_quantity FROM matched
WHERE l_quantity=(SELECT max(l_quantity) FROM matched) ORDER BY l_orderkey,l_linenumber;
SELECT 'Q11b' AS question,count(*) AS result_rows FROM q11b;
WITH matched AS (
 SELECT l_orderkey,l_linenumber,l_quantity,l_shipdate,o_orderdate
 FROM lineitem JOIN orders ON l_orderkey=o_orderkey
 JOIN customer ON o_custkey=c_custkey JOIN nation ON c_nationkey=n_nationkey
 WHERE n_name='ALGERIA' AND o_orderdate BETWEEN DATE '2015-01-01' AND DATE '2015-02-02'
)
SELECT l_orderkey,l_linenumber,l_shipdate,o_orderdate,l_quantity FROM matched
WHERE l_quantity=(SELECT max(l_quantity) FROM matched) ORDER BY l_orderkey,l_linenumber
LIMIT 4;

\echo Q12a
CREATE TEMP VIEW q12a AS SELECT count(DISTINCT p_mfgr) AS manufacturers FROM part WHERE p_brand='Brand#13';
SELECT 'Q12a' AS question,count(*) AS result_rows FROM q12a;
SELECT count(DISTINCT p_mfgr) AS manufacturers FROM part WHERE p_brand='Brand#13'
LIMIT 4;

\echo Q12b
CREATE TEMP VIEW q12b AS
SELECT p_mfgr,p_type,p_retailprice,count(DISTINCT s_suppkey) AS supplier_number
FROM part JOIN partsupp ON p_partkey=ps_partkey JOIN supplier ON ps_suppkey=s_suppkey
WHERE p_brand='Brand#13' GROUP BY p_mfgr,p_type,p_retailprice
ORDER BY p_retailprice DESC,p_mfgr,p_type;
SELECT 'Q12b' AS question,count(*) AS result_rows FROM q12b;
SELECT p_mfgr,p_type,p_retailprice,count(DISTINCT s_suppkey) AS supplier_number
FROM part JOIN partsupp ON p_partkey=ps_partkey JOIN supplier ON ps_suppkey=s_suppkey
WHERE p_brand='Brand#13' GROUP BY p_mfgr,p_type,p_retailprice
ORDER BY p_retailprice DESC,p_mfgr,p_type
LIMIT 4;

\echo Q13
CREATE TEMP VIEW q13 AS
SELECT p_partkey,ps_supplycost,round(avg(p_retailprice),2) AS avgretailprice
FROM part JOIN partsupp ON p_partkey=ps_partkey WHERE p_size BETWEEN 7 AND 14
GROUP BY p_partkey,ps_supplycost ORDER BY avgretailprice DESC,p_partkey,ps_supplycost;
SELECT 'Q13' AS question,count(*) AS result_rows FROM q13;
SELECT p_partkey,ps_supplycost,round(avg(p_retailprice),2) AS avgretailprice
FROM part JOIN partsupp ON p_partkey=ps_partkey WHERE p_size BETWEEN 7 AND 14
GROUP BY p_partkey,ps_supplycost ORDER BY avgretailprice DESC,p_partkey,ps_supplycost
LIMIT 4;

\echo Q14a
CREATE TEMP VIEW q14a AS
SELECT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
WHERE o_orderkey IN (SELECT l_orderkey FROM lineitem WHERE l_discount<0.01)
ORDER BY o_orderkey;
SELECT 'Q14a' AS question,count(*) AS result_rows FROM q14a;
SELECT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
WHERE o_orderkey IN (SELECT l_orderkey FROM lineitem WHERE l_discount<0.01)
ORDER BY o_orderkey
LIMIT 4;

\echo Q14b
CREATE TEMP VIEW q14b AS
SELECT DISTINCT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
JOIN lineitem ON o_orderkey=l_orderkey WHERE l_discount<0.01 ORDER BY o_orderkey;
SELECT 'Q14b' AS question,count(*) AS result_rows FROM q14b;
SELECT DISTINCT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
JOIN lineitem ON o_orderkey=l_orderkey WHERE l_discount<0.01 ORDER BY o_orderkey
LIMIT 4;

\echo Q15_1
CREATE TEMP VIEW q15_1 AS
SELECT l_linenumber,l_orderkey,l_tax FROM lineitem
WHERE l_quantity>SOME(
 SELECT DISTINCT l_quantity FROM lineitem
 WHERE l_shipdate BETWEEN DATE '2015-01-01' AND DATE '2015-02-02'
) ORDER BY l_orderkey,l_linenumber;
SELECT 'Q15_1' AS question,count(*) AS result_rows FROM q15_1;
SELECT l_linenumber,l_orderkey,l_tax FROM lineitem
WHERE l_quantity>SOME(
 SELECT DISTINCT l_quantity FROM lineitem
 WHERE l_shipdate BETWEEN DATE '2015-01-01' AND DATE '2015-02-02'
) ORDER BY l_orderkey,l_linenumber
LIMIT 4;

\echo Q15_2
CREATE TEMP VIEW q15_2 AS
SELECT o_orderkey,o_custkey,o_clerk FROM orders
WHERE o_orderstatus='O' AND o_totalprice>SOME(
 SELECT o_totalprice FROM orders WHERE o_orderdate>=DATE '2021-01-01'
) ORDER BY o_orderkey;
SELECT 'Q15_2' AS question,count(*) AS result_rows FROM q15_2;
SELECT o_orderkey,o_custkey,o_clerk FROM orders
WHERE o_orderstatus='O' AND o_totalprice>SOME(
 SELECT o_totalprice FROM orders WHERE o_orderdate>=DATE '2021-01-01'
) ORDER BY o_orderkey
LIMIT 4;

\echo Q16_1
CREATE TEMP VIEW q16_1 AS
WITH shipped AS (
 SELECT l_suppkey,sum(l_quantity) AS quantity FROM lineitem
 WHERE l_shipdate>=DATE '2019-01-01' AND l_shipdate<DATE '2020-01-01'
 GROUP BY l_suppkey
)
SELECT * FROM shipped WHERE quantity>=ALL(SELECT quantity FROM shipped)
ORDER BY l_suppkey;
SELECT 'Q16_1' AS question,count(*) AS result_rows FROM q16_1;
WITH shipped AS (
 SELECT l_suppkey,sum(l_quantity) AS quantity FROM lineitem
 WHERE l_shipdate>=DATE '2019-01-01' AND l_shipdate<DATE '2020-01-01'
 GROUP BY l_suppkey
)
SELECT * FROM shipped WHERE quantity>=ALL(SELECT quantity FROM shipped)
ORDER BY l_suppkey
LIMIT 4;

\echo Q16_2
CREATE TEMP VIEW q16_2 AS
SELECT s_name,s_suppkey,s_phone,s_acctbal FROM supplier
WHERE s_acctbal>=ALL(SELECT s_acctbal FROM supplier) ORDER BY s_suppkey;
SELECT 'Q16_2' AS question,count(*) AS result_rows FROM q16_2;
SELECT s_name,s_suppkey,s_phone,s_acctbal FROM supplier
WHERE s_acctbal>=ALL(SELECT s_acctbal FROM supplier) ORDER BY s_suppkey
LIMIT 4;

\echo Q17_1
CREATE TEMP VIEW q17_1 AS
SELECT s_suppkey,s_name,s_acctbal FROM supplier s WHERE s_acctbal>5000
AND EXISTS(SELECT 1 FROM nation n WHERE n.n_nationkey=s.s_nationkey AND n.n_name='JAPAN')
ORDER BY s_suppkey;
SELECT 'Q17_1' AS question,count(*) AS result_rows FROM q17_1;
SELECT s_suppkey,s_name,s_acctbal FROM supplier s WHERE s_acctbal>5000
AND EXISTS(SELECT 1 FROM nation n WHERE n.n_nationkey=s.s_nationkey AND n.n_name='JAPAN')
ORDER BY s_suppkey
LIMIT 4;

\echo Q17_2
CREATE TEMP VIEW q17_2 AS
SELECT s_suppkey,s_name FROM supplier s
WHERE NOT (NOT EXISTS(
 SELECT p_partkey FROM part
 EXCEPT
 SELECT ps_partkey FROM partsupp WHERE ps_suppkey=s.s_suppkey
)) ORDER BY s_suppkey;
SELECT 'Q17_2' AS question,count(*) AS result_rows FROM q17_2;
SELECT s_suppkey,s_name FROM supplier s
WHERE NOT (NOT EXISTS(
 SELECT p_partkey FROM part
 EXCEPT
 SELECT ps_partkey FROM partsupp WHERE ps_suppkey=s.s_suppkey
)) ORDER BY s_suppkey
LIMIT 4;

\echo Q18
CREATE TEMP VIEW q18 AS
SELECT n_nationkey,n_name,count(*) AS customer_count FROM nation
JOIN customer ON n_nationkey=c_nationkey
GROUP BY n_nationkey,n_name HAVING count(*)>=3 ORDER BY n_nationkey;
SELECT 'Q18' AS question,count(*) AS result_rows FROM q18;
SELECT n_nationkey,n_name,count(*) AS customer_count FROM nation
JOIN customer ON n_nationkey=c_nationkey
GROUP BY n_nationkey,n_name HAVING count(*)>=3 ORDER BY n_nationkey
LIMIT 4;

\echo Q19
CREATE TEMP VIEW q19 AS
SELECT p_partkey,p_size,supplier_count FROM part JOIN (
 SELECT ps_partkey,count(*) AS supplier_count FROM partsupp
 GROUP BY ps_partkey HAVING count(*)>2
) AS multi ON ps_partkey=p_partkey WHERE p_size>20 ORDER BY p_partkey;
SELECT 'Q19' AS question,count(*) AS result_rows FROM q19;
SELECT p_partkey,p_size,supplier_count FROM part JOIN (
 SELECT ps_partkey,count(*) AS supplier_count FROM partsupp
 GROUP BY ps_partkey HAVING count(*)>2
) AS multi ON ps_partkey=p_partkey WHERE p_size>20 ORDER BY p_partkey
LIMIT 4;

\echo Q20
CREATE TEMP VIEW q20 AS
WITH multi AS (
 SELECT ps_partkey,count(*) AS supplier_count FROM partsupp
 GROUP BY ps_partkey HAVING count(*)>2
)
SELECT p_partkey,p_size,supplier_count FROM part JOIN multi ON ps_partkey=p_partkey
WHERE p_size>20 ORDER BY p_partkey;
SELECT 'Q20' AS question,count(*) AS result_rows FROM q20;
WITH multi AS (
 SELECT ps_partkey,count(*) AS supplier_count FROM partsupp
 GROUP BY ps_partkey HAVING count(*)>2
)
SELECT p_partkey,p_size,supplier_count FROM part JOIN multi ON ps_partkey=p_partkey
WHERE p_size>20 ORDER BY p_partkey
LIMIT 4;

\echo Q21
CREATE TEMP VIEW q21 AS
WITH supplier_max AS (
 SELECT ps_suppkey,max(ps_availqty) AS quantity FROM partsupp GROUP BY ps_suppkey
)
SELECT ps_suppkey,quantity FROM supplier_max
WHERE quantity=(SELECT max(quantity) FROM supplier_max) ORDER BY ps_suppkey;
SELECT 'Q21' AS question,count(*) AS result_rows FROM q21;
WITH supplier_max AS (
 SELECT ps_suppkey,max(ps_availqty) AS quantity FROM partsupp GROUP BY ps_suppkey
)
SELECT ps_suppkey,quantity FROM supplier_max
WHERE quantity=(SELECT max(quantity) FROM supplier_max) ORDER BY ps_suppkey
LIMIT 4;

\echo Q22
CREATE TEMP VIEW q22 AS
SELECT count(*) AS duplicate_groups FROM (
 SELECT l_orderkey,l_partkey,l_suppkey,l_linenumber FROM lineitem
 GROUP BY l_orderkey,l_partkey,l_suppkey,l_linenumber HAVING count(*)>1
) AS duplicates;
SELECT 'Q22' AS question,count(*) AS result_rows FROM q22;
SELECT count(*) AS duplicate_groups FROM (
 SELECT l_orderkey,l_partkey,l_suppkey,l_linenumber FROM lineitem
 GROUP BY l_orderkey,l_partkey,l_suppkey,l_linenumber HAVING count(*)>1
) AS duplicates
LIMIT 4;

\echo Q23a
CREATE TEMP VIEW q23a AS
SELECT l_partkey,count(DISTINCT l_extendedprice) AS price_count
FROM lineitem GROUP BY l_partkey HAVING count(DISTINCT l_extendedprice)>1
ORDER BY l_partkey;
SELECT 'Q23a' AS question,count(*) AS result_rows FROM q23a;
SELECT l_partkey,count(DISTINCT l_extendedprice) AS price_count
FROM lineitem GROUP BY l_partkey HAVING count(DISTINCT l_extendedprice)>1
ORDER BY l_partkey
LIMIT 4;

\echo Q23b
CREATE TEMP VIEW q23b AS
WITH violation AS (
 SELECT l_partkey FROM lineitem GROUP BY l_partkey HAVING count(DISTINCT l_extendedprice)>1
)
SELECT l_orderkey,l_linenumber,lineitem.l_partkey,l_quantity,l_extendedprice
FROM lineitem JOIN violation ON lineitem.l_partkey=violation.l_partkey
ORDER BY lineitem.l_partkey,l_orderkey,l_linenumber;
SELECT 'Q23b' AS question,count(*) AS result_rows FROM q23b;
WITH violation AS (
 SELECT l_partkey FROM lineitem GROUP BY l_partkey HAVING count(DISTINCT l_extendedprice)>1
)
SELECT l_orderkey,l_linenumber,lineitem.l_partkey,l_quantity,l_extendedprice
FROM lineitem JOIN violation ON lineitem.l_partkey=violation.l_partkey
ORDER BY lineitem.l_partkey,l_orderkey,l_linenumber
LIMIT 4;

\echo Q29
CREATE TEMP VIEW q29 AS
SELECT o_orderkey,o_totalprice,rank() OVER(ORDER BY o_totalprice DESC) AS order_rank
FROM orders ORDER BY order_rank,o_orderkey;
SELECT 'Q29' AS question,count(*) AS result_rows FROM q29;
SELECT o_orderkey,o_totalprice,rank() OVER(ORDER BY o_totalprice DESC) AS order_rank
FROM orders ORDER BY order_rank,o_orderkey
LIMIT 4;
\echo Q23_COUNTEREXAMPLE
SELECT * FROM q23b WHERE l_partkey=1 ORDER BY l_orderkey,l_linenumber LIMIT 4;
SELECT l_partkey,min(l_extendedprice),max(l_extendedprice) FROM lineitem WHERE l_partkey=1 GROUP BY l_partkey;
\echo SET_COMPARE_Q02a_Q02b
SELECT 'Q02a/Q02b' AS comparison, count(*) AS symmetric_difference FROM ((SELECT * FROM q02a EXCEPT SELECT * FROM q02b) UNION ALL (SELECT * FROM q02b EXCEPT SELECT * FROM q02a)) AS delta;
\echo SET_COMPARE_Q05a_Q05b
SELECT 'Q05a/Q05b' AS comparison, count(*) AS symmetric_difference FROM ((SELECT * FROM q05a EXCEPT SELECT * FROM q05b) UNION ALL (SELECT * FROM q05b EXCEPT SELECT * FROM q05a)) AS delta;
\echo SET_COMPARE_Q06a_Q06b
SELECT 'Q06a/Q06b' AS comparison, count(*) AS symmetric_difference FROM ((SELECT * FROM q06a EXCEPT SELECT * FROM q06b) UNION ALL (SELECT * FROM q06b EXCEPT SELECT * FROM q06a)) AS delta;
\echo SET_COMPARE_Q06b_Q06c
SELECT 'Q06b/Q06c' AS comparison, count(*) AS symmetric_difference FROM ((SELECT * FROM q06b EXCEPT SELECT * FROM q06c) UNION ALL (SELECT * FROM q06c EXCEPT SELECT * FROM q06b)) AS delta;
\echo SET_COMPARE_Q14a_Q14b
SELECT 'Q14a/Q14b' AS comparison, count(*) AS symmetric_difference FROM ((SELECT * FROM q14a EXCEPT SELECT * FROM q14b) UNION ALL (SELECT * FROM q14b EXCEPT SELECT * FROM q14a)) AS delta;
\echo SET_COMPARE_Q19_Q20
SELECT 'Q19/Q20' AS comparison, count(*) AS symmetric_difference FROM ((SELECT * FROM q19 EXCEPT SELECT * FROM q20) UNION ALL (SELECT * FROM q20 EXCEPT SELECT * FROM q19)) AS delta;
\echo Q05_BRANCH_COUNTS
SELECT count(*) AS shipdate_match FROM lineitem WHERE l_shipdate < DATE '2016-01-01';
SELECT count(*) AS quantity_match FROM lineitem WHERE l_quantity>100;
\echo TIMING_Q02a_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT DISTINCT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
\echo TIMING_Q02b_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
\echo TIMING_Q05a_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
\echo TIMING_Q05b_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION ALL
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
\echo TIMING_Q06a_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
\echo TIMING_Q06b_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT ALL
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
\echo TIMING_Q06c_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
WHERE s_acctbal=(SELECT max(s_acctbal) FROM supplier) ORDER BY s_suppkey;
\echo TIMING_Q14a_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
WHERE o_orderkey IN (SELECT l_orderkey FROM lineitem WHERE l_discount<0.01)
ORDER BY o_orderkey;
\echo TIMING_Q14b_RUN1
EXPLAIN (ANALYZE, TIMING OFF) SELECT DISTINCT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
JOIN lineitem ON o_orderkey=l_orderkey WHERE l_discount<0.01 ORDER BY o_orderkey;
\echo TIMING_Q14b_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT DISTINCT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
JOIN lineitem ON o_orderkey=l_orderkey WHERE l_discount<0.01 ORDER BY o_orderkey;
\echo TIMING_Q14a_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
WHERE o_orderkey IN (SELECT l_orderkey FROM lineitem WHERE l_discount<0.01)
ORDER BY o_orderkey;
\echo TIMING_Q06c_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
WHERE s_acctbal=(SELECT max(s_acctbal) FROM supplier) ORDER BY s_suppkey;
\echo TIMING_Q06b_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT ALL
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
\echo TIMING_Q06a_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
\echo TIMING_Q05b_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION ALL
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
\echo TIMING_Q05a_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
\echo TIMING_Q02b_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
\echo TIMING_Q02a_RUN2
EXPLAIN (ANALYZE, TIMING OFF) SELECT DISTINCT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
\echo TIMING_Q02a_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT DISTINCT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
\echo TIMING_Q02b_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey, l_suppkey, l_extendedprice
FROM lineitem WHERE l_quantity BETWEEN 10 AND 30 AND l_returnflag='N'
  AND l_extendedprice >= 20000
ORDER BY l_extendedprice DESC, l_orderkey, l_suppkey;
\echo TIMING_Q05a_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
\echo TIMING_Q05b_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT l_orderkey FROM lineitem WHERE l_shipdate < DATE '2016-01-01'
UNION ALL
SELECT l_orderkey FROM lineitem WHERE l_quantity>100
ORDER BY l_orderkey;
\echo TIMING_Q06a_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
\echo TIMING_Q06b_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
EXCEPT ALL
SELECT a.s_suppkey,a.s_name,a.s_acctbal
FROM supplier a JOIN supplier b ON a.s_acctbal < b.s_acctbal
ORDER BY s_suppkey;
\echo TIMING_Q06c_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT s_suppkey,s_name,s_acctbal FROM supplier
WHERE s_acctbal=(SELECT max(s_acctbal) FROM supplier) ORDER BY s_suppkey;
\echo TIMING_Q14a_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
WHERE o_orderkey IN (SELECT l_orderkey FROM lineitem WHERE l_discount<0.01)
ORDER BY o_orderkey;
\echo TIMING_Q14b_RUN3
EXPLAIN (ANALYZE, TIMING OFF) SELECT DISTINCT o_orderkey,c_name FROM orders JOIN customer ON o_custkey=c_custkey
JOIN lineitem ON o_orderkey=l_orderkey WHERE l_discount<0.01 ORDER BY o_orderkey;
