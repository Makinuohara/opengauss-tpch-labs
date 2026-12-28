\set ON_ERROR_STOP on
\timing on
\echo Q24
BEGIN;
INSERT INTO orders VALUES
 (1200001,20045,'F',61365.24,DATE '2017-03-19','2-HIGH','Clerk#000000098',0,'lab2')
RETURNING o_orderkey,o_custkey,o_totalprice,o_orderdate;
ROLLBACK;
SELECT count(*) AS after_rollback FROM orders WHERE o_orderkey=1200001;

\echo Q25
BEGIN;
INSERT INTO partsupp (ps_partkey,ps_suppkey,ps_availqty,ps_supplycost,ps_comment)
SELECT 20,src.ps_suppkey,src.ps_availqty,src.ps_supplycost,src.ps_comment
FROM partsupp src WHERE src.ps_partkey=32
AND NOT EXISTS(SELECT 1 FROM partsupp dst WHERE dst.ps_partkey=20 AND dst.ps_suppkey=src.ps_suppkey)
RETURNING ps_partkey,ps_suppkey;
SELECT count(*) AS part20_supplier_count FROM partsupp WHERE ps_partkey=20;
ROLLBACK;
SELECT count(*) AS after_rollback FROM partsupp WHERE ps_partkey=20;

\echo Q26
BEGIN;
SELECT count(*) AS matched_before FROM lineitem WHERE l_returnflag='R';
DELETE FROM lineitem WHERE l_returnflag='R';
SELECT count(*) AS matched_after FROM lineitem WHERE l_returnflag='R';
ROLLBACK;
SELECT count(*) AS after_rollback FROM lineitem WHERE l_returnflag='R';

\echo Q27
BEGIN;
SELECT l.l_orderkey,l.l_linenumber,l.l_commitdate,l.l_receiptdate
FROM lineitem l JOIN orders o ON l.l_orderkey=o.o_orderkey
WHERE o.o_orderdate>=DATE '2020-01-01' ORDER BY l.l_orderkey,l.l_linenumber LIMIT 3;
UPDATE lineitem l SET l_receiptdate=l.l_commitdate
FROM orders o WHERE l.l_orderkey=o.o_orderkey AND o.o_orderdate>=DATE '2020-01-01';
SELECT l.l_orderkey,l.l_linenumber,l.l_commitdate,l.l_receiptdate
FROM lineitem l JOIN orders o ON l.l_orderkey=o.o_orderkey
WHERE o.o_orderdate>=DATE '2020-01-01' ORDER BY l.l_orderkey,l.l_linenumber LIMIT 3;
SELECT count(*) AS eligible_but_different
FROM lineitem l JOIN orders o ON l.l_orderkey=o.o_orderkey
WHERE o.o_orderdate>=DATE '2020-01-01' AND l.l_receiptdate<>l.l_commitdate;
ROLLBACK;

\echo Q28
BEGIN;
CREATE TEMP TABLE before_q28 AS
SELECT l_orderkey,l_linenumber,l_commitdate FROM lineitem;
UPDATE lineitem l
SET l_commitdate=l.l_commitdate + CASE WHEN o.o_orderpriority IN ('4-NOT SPECIFIED','5-LOW') THEN 2 ELSE 1 END
FROM orders o WHERE l.l_orderkey=o.o_orderkey;
SELECT o.o_orderpriority,l.l_commitdate-b.l_commitdate AS days_added,count(*) AS affected
FROM lineitem l JOIN before_q28 b
ON l.l_orderkey=b.l_orderkey AND l.l_linenumber=b.l_linenumber
JOIN orders o ON l.l_orderkey=o.o_orderkey
GROUP BY o.o_orderpriority,l.l_commitdate-b.l_commitdate ORDER BY o.o_orderpriority;
ROLLBACK;
SELECT count(*) AS final_line_count FROM lineitem;
