\set ON_ERROR_STOP on

\pset pager off

\pset format unaligned

\pset tuples_only on

\echo LAB6_ENV

SELECT version();

SET query_dop=1;

SET work_mem='64MB';

CREATE SCHEMA review6_57;


SET search_path TO review6_57, public;

CREATE TABLE lineitem_base AS SELECT * FROM public.lineitem;
CREATE TABLE lineitem_idx AS SELECT * FROM public.lineitem;
CREATE TABLE supplier_small AS SELECT * FROM public.supplier;
CREATE TABLE region_plan AS SELECT * FROM public.region;
ANALYZE lineitem_base;
ANALYZE lineitem_idx;
ANALYZE supplier_small;
ANALYZE region_plan;
SELECT 'NEW_OBJECTS',schemaname, count(*) FROM pg_tables WHERE schemaname='review6_57' GROUP BY 2;
SELECT 'COPY_DIFF', count(*) FROM (
(SELECT * FROM lineitem_base EXCEPT ALL SELECT * FROM lineitem_idx)
UNION ALL (SELECT * FROM lineitem_idx EXCEPT ALL SELECT * FROM lineitem_base)) q;


BEGIN;
\echo LAB6_BASIC_SELECT_AND_DML

SELECT 'RETAIL_AND_SUPPLIER',count(*) FROM part p JOIN partsupp ps
 ON p.p_partkey=ps.ps_partkey WHERE p.p_retailprice<920 AND ps.ps_suppkey=5;
EXPLAIN (ANALYZE, TIMING OFF, BUFFERS)
SELECT p.p_partkey FROM part p JOIN partsupp ps ON p.p_partkey=ps.ps_partkey
 WHERE p.p_retailprice<920 AND ps.ps_suppkey=5;
SELECT 'ALGERIA_CUSTOMERS',count(*) FROM customer c JOIN nation n
 ON c.c_nationkey=n.n_nationkey WHERE c.c_acctbal<1000 AND n.n_name='ALGERIA';
EXPLAIN (ANALYZE, TIMING OFF, BUFFERS)
SELECT c.c_name,c.c_phone FROM customer c JOIN nation n ON c.c_nationkey=n.n_nationkey
 WHERE c.c_acctbal<1000 AND n.n_name='ALGERIA';
SAVEPOINT safe_dml;
EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) INSERT INTO region_plan VALUES(999,'LAB',NULL) RETURNING r_regionkey;
EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) UPDATE region_plan SET r_comment='LAB' WHERE r_regionkey=999 RETURNING r_regionkey;
EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) DELETE FROM region_plan WHERE r_regionkey=999 RETURNING r_regionkey;
ROLLBACK TO safe_dml;
SELECT 'DML_RESTORED',count(*) FROM region_plan;

CREATE VIEW supplier_bal AS SELECT s_suppkey,s_acctbal FROM public.supplier;

CREATE TEMP VIEW direct_form AS SELECT s_suppkey FROM public.supplier WHERE s_acctbal>9000;

CREATE TEMP VIEW view_form AS SELECT s_suppkey FROM supplier_bal WHERE s_acctbal>9000;

CREATE TEMP VIEW cte_form AS WITH balances AS (SELECT s_suppkey,s_acctbal FROM public.supplier)
                 SELECT s_suppkey FROM balances WHERE s_acctbal>9000;

SELECT 'COMPARE_VIEW',(SELECT count(*) FROM direct_form),(SELECT count(*) FROM view_form),
  (SELECT count(*) FROM (
    (SELECT * FROM direct_form EXCEPT ALL SELECT * FROM view_form)
    UNION ALL (SELECT * FROM view_form EXCEPT ALL SELECT * FROM direct_form)
  ) AS differences);

SELECT 'COMPARE_VIEW',(SELECT count(*) FROM direct_form),(SELECT count(*) FROM cte_form),
  (SELECT count(*) FROM (
    (SELECT * FROM direct_form EXCEPT ALL SELECT * FROM cte_form)
    UNION ALL (SELECT * FROM cte_form EXCEPT ALL SELECT * FROM direct_form)
  ) AS differences);

\echo PLAN_VIEW_direct_form_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM direct_form;

\echo PLAN_VIEW_view_form_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM view_form;

\echo PLAN_VIEW_cte_form_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM cte_form;

\echo PLAN_VIEW_cte_form_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM cte_form;

\echo PLAN_VIEW_view_form_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM view_form;

\echo PLAN_VIEW_direct_form_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM direct_form;

\echo PLAN_VIEW_direct_form_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM direct_form;

\echo PLAN_VIEW_view_form_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM view_form;

\echo PLAN_VIEW_cte_form_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM cte_form;

CREATE INDEX lineitem_combo ON lineitem_idx(l_quantity,l_tax,l_extendedprice);

CREATE TEMP VIEW before_idx AS SELECT * FROM lineitem_base WHERE l_quantity=24;

CREATE TEMP VIEW with_prefix AS SELECT * FROM lineitem_idx WHERE l_quantity=24;

SELECT 'COMPARE_Q1_PREFIX',(SELECT count(*) FROM before_idx),(SELECT count(*) FROM with_prefix),
  (SELECT count(*) FROM (
    (SELECT * FROM before_idx EXCEPT ALL SELECT * FROM with_prefix)
    UNION ALL (SELECT * FROM with_prefix EXCEPT ALL SELECT * FROM before_idx)
  ) AS differences);

\echo PLAN_Q1_PREFIX_before_idx_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM before_idx;

\echo PLAN_Q1_PREFIX_with_prefix_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_prefix;

\echo PLAN_Q1_PREFIX_with_prefix_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_prefix;

\echo PLAN_Q1_PREFIX_before_idx_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM before_idx;

\echo PLAN_Q1_PREFIX_before_idx_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM before_idx;

\echo PLAN_Q1_PREFIX_with_prefix_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_prefix;

CREATE TEMP VIEW before_tax AS SELECT * FROM lineitem_base WHERE l_tax=0.02;

CREATE TEMP VIEW tax_only AS SELECT * FROM lineitem_idx WHERE l_tax=0.02;

SELECT 'COMPARE_Q1_NONPREFIX',(SELECT count(*) FROM before_tax),(SELECT count(*) FROM tax_only),
  (SELECT count(*) FROM (
    (SELECT * FROM before_tax EXCEPT ALL SELECT * FROM tax_only)
    UNION ALL (SELECT * FROM tax_only EXCEPT ALL SELECT * FROM before_tax)
  ) AS differences);

\echo PLAN_Q1_NONPREFIX_before_tax_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM before_tax;

\echo PLAN_Q1_NONPREFIX_tax_only_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM tax_only;

\echo PLAN_Q1_NONPREFIX_tax_only_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM tax_only;

\echo PLAN_Q1_NONPREFIX_before_tax_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM before_tax;

\echo PLAN_Q1_NONPREFIX_before_tax_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM before_tax;

\echo PLAN_Q1_NONPREFIX_tax_only_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM tax_only;

DROP INDEX lineitem_combo;

CREATE INDEX lineitem_supplier ON lineitem_idx(l_suppkey);

CREATE TEMP VIEW join_before AS SELECT l.l_orderkey,l.l_linenumber,s.s_phone FROM lineitem_base l
  JOIN public.supplier s ON s.s_suppkey=l.l_suppkey WHERE l.l_suppkey=10;

CREATE TEMP VIEW join_indexed AS SELECT l.l_orderkey,l.l_linenumber,s.s_phone FROM lineitem_idx l
  JOIN public.supplier s ON s.s_suppkey=l.l_suppkey WHERE l.l_suppkey=10;

SELECT 'COMPARE_Q2_JOIN',(SELECT count(*) FROM join_before),(SELECT count(*) FROM join_indexed),
  (SELECT count(*) FROM (
    (SELECT * FROM join_before EXCEPT ALL SELECT * FROM join_indexed)
    UNION ALL (SELECT * FROM join_indexed EXCEPT ALL SELECT * FROM join_before)
  ) AS differences);

\echo PLAN_Q2_JOIN_join_before_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM join_before;

\echo PLAN_Q2_JOIN_join_indexed_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM join_indexed;

\echo PLAN_Q2_JOIN_join_indexed_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM join_indexed;

\echo PLAN_Q2_JOIN_join_before_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM join_before;

\echo PLAN_Q2_JOIN_join_before_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM join_before;

\echo PLAN_Q2_JOIN_join_indexed_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM join_indexed;

DROP INDEX lineitem_supplier;

CREATE INDEX supplier_small_key ON supplier_small(s_suppkey);

CREATE TEMP VIEW small_auto AS SELECT s_suppkey FROM supplier_small;

CREATE TEMP VIEW small_forced AS SELECT s_suppkey FROM supplier_small;

SELECT 'COMPARE_Q3_SMALL',(SELECT count(*) FROM small_auto),(SELECT count(*) FROM small_forced),
  (SELECT count(*) FROM (
    (SELECT * FROM small_auto EXCEPT ALL SELECT * FROM small_forced)
    UNION ALL (SELECT * FROM small_forced EXCEPT ALL SELECT * FROM small_auto)
  ) AS differences);

\echo PLAN_Q3_SMALL_small_auto_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM small_auto;

SET LOCAL enable_seqscan=off;

\echo PLAN_Q3_SMALL_small_forced_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM small_forced;

SET LOCAL enable_seqscan=on;

SET LOCAL enable_seqscan=off;

\echo PLAN_Q3_SMALL_small_forced_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM small_forced;

SET LOCAL enable_seqscan=on;

\echo PLAN_Q3_SMALL_small_auto_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM small_auto;

\echo PLAN_Q3_SMALL_small_auto_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM small_auto;

SET LOCAL enable_seqscan=off;

\echo PLAN_Q3_SMALL_small_forced_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM small_forced;

SET LOCAL enable_seqscan=on;

CREATE INDEX lineitem_price_discount ON lineitem_idx(l_extendedprice,l_discount);
CREATE INDEX lineitem_qty ON lineitem_idx(l_quantity);

CREATE TEMP VIEW with_abs AS SELECT DISTINCT b.l_orderkey FROM lineitem_idx a CROSS JOIN lineitem_idx b
  WHERE a.l_extendedprice=16473.51 AND a.l_discount=0.04 AND abs(a.l_quantity-b.l_quantity)<20;

CREATE TEMP VIEW with_range AS SELECT DISTINCT b.l_orderkey FROM lineitem_idx a CROSS JOIN lineitem_idx b
  WHERE a.l_extendedprice=16473.51 AND a.l_discount=0.04 AND b.l_quantity>a.l_quantity-20 AND b.l_quantity<a.l_quantity+20;

SELECT 'COMPARE_Q4_FUNCTION',(SELECT count(*) FROM with_abs),(SELECT count(*) FROM with_range),
  (SELECT count(*) FROM (
    (SELECT * FROM with_abs EXCEPT ALL SELECT * FROM with_range)
    UNION ALL (SELECT * FROM with_range EXCEPT ALL SELECT * FROM with_abs)
  ) AS differences);

\echo PLAN_Q4_FUNCTION_with_abs_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_abs;

\echo PLAN_Q4_FUNCTION_with_range_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_range;

\echo PLAN_Q4_FUNCTION_with_range_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_range;

\echo PLAN_Q4_FUNCTION_with_abs_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_abs;

\echo PLAN_Q4_FUNCTION_with_abs_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_abs;

\echo PLAN_Q4_FUNCTION_with_range_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_range;

DROP INDEX lineitem_price_discount;

CREATE TEMP VIEW with_in AS SELECT p.p_name FROM public.part p WHERE p.p_partkey IN
    (SELECT ps_partkey FROM public.partsupp WHERE ps_suppkey=1002);

CREATE TEMP VIEW with_join AS SELECT p.p_name FROM public.part p JOIN public.partsupp ps
    ON p.p_partkey=ps.ps_partkey WHERE ps.ps_suppkey=1002;

SELECT 'COMPARE_Q5_NESTED',(SELECT count(*) FROM with_in),(SELECT count(*) FROM with_join),
  (SELECT count(*) FROM (
    (SELECT * FROM with_in EXCEPT ALL SELECT * FROM with_join)
    UNION ALL (SELECT * FROM with_join EXCEPT ALL SELECT * FROM with_in)
  ) AS differences);

\echo PLAN_Q5_NESTED_with_in_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_in;

\echo PLAN_Q5_NESTED_with_join_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_join;

\echo PLAN_Q5_NESTED_with_join_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_join;

\echo PLAN_Q5_NESTED_with_in_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_in;

\echo PLAN_Q5_NESTED_with_in_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_in;

\echo PLAN_Q5_NESTED_with_join_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_join;

CREATE TEMP VIEW with_or AS SELECT l_orderkey,l_linenumber FROM lineitem_idx
    WHERE l_tax=0.06 AND (l_quantity=36 OR l_discount=0.09);

CREATE TEMP VIEW with_union AS SELECT l_orderkey,l_linenumber FROM lineitem_idx WHERE l_tax=0.06 AND l_quantity=36
    UNION SELECT l_orderkey,l_linenumber FROM lineitem_idx WHERE l_tax=0.06 AND l_discount=0.09;

SELECT 'COMPARE_Q6_OR',(SELECT count(*) FROM with_or),(SELECT count(*) FROM with_union),
  (SELECT count(*) FROM (
    (SELECT * FROM with_or EXCEPT ALL SELECT * FROM with_union)
    UNION ALL (SELECT * FROM with_union EXCEPT ALL SELECT * FROM with_or)
  ) AS differences);

\echo PLAN_Q6_OR_with_or_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_or;

\echo PLAN_Q6_OR_with_union_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_union;

\echo PLAN_Q6_OR_with_union_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_union;

\echo PLAN_Q6_OR_with_or_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_or;

\echo PLAN_Q6_OR_with_or_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_or;

\echo PLAN_Q6_OR_with_union_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM with_union;

SELECT 'OR_CHECK',
 sum(CASE WHEN l_quantity=36 THEN 1 ELSE 0 END),
 sum(CASE WHEN l_discount=0.09 THEN 1 ELSE 0 END),
 sum(CASE WHEN l_quantity=36 AND l_discount=0.09 THEN 1 ELSE 0 END)
FROM lineitem_idx WHERE l_tax=0.06;
DROP INDEX lineitem_qty;
CREATE INDEX group_supp_idx ON lineitem_idx(l_suppkey);
CREATE INDEX group_price_idx ON lineitem_idx(l_extendedprice);

CREATE TEMP VIEW group_before AS SELECT l_suppkey,avg(l_extendedprice) AS avg_price FROM lineitem_base GROUP BY l_suppkey;

CREATE TEMP VIEW group_indexed AS SELECT l_suppkey,avg(l_extendedprice) AS avg_price FROM lineitem_idx GROUP BY l_suppkey;

CREATE TEMP VIEW group_forced AS SELECT l_suppkey,avg(l_extendedprice) AS avg_price FROM lineitem_idx GROUP BY l_suppkey;

SELECT 'COMPARE_Q7_GROUP',(SELECT count(*) FROM group_before),(SELECT count(*) FROM group_indexed),
  (SELECT count(*) FROM (
    (SELECT * FROM group_before EXCEPT ALL SELECT * FROM group_indexed)
    UNION ALL (SELECT * FROM group_indexed EXCEPT ALL SELECT * FROM group_before)
  ) AS differences);

SELECT 'COMPARE_Q7_GROUP',(SELECT count(*) FROM group_before),(SELECT count(*) FROM group_forced),
  (SELECT count(*) FROM (
    (SELECT * FROM group_before EXCEPT ALL SELECT * FROM group_forced)
    UNION ALL (SELECT * FROM group_forced EXCEPT ALL SELECT * FROM group_before)
  ) AS differences);

\echo PLAN_Q7_GROUP_group_before_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_before;

\echo PLAN_Q7_GROUP_group_indexed_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_indexed;

SET LOCAL enable_seqscan=off;

\echo PLAN_Q7_GROUP_group_forced_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_forced;

SET LOCAL enable_seqscan=on;

SET LOCAL enable_seqscan=off;

\echo PLAN_Q7_GROUP_group_forced_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_forced;

SET LOCAL enable_seqscan=on;

\echo PLAN_Q7_GROUP_group_indexed_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_indexed;

\echo PLAN_Q7_GROUP_group_before_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_before;

\echo PLAN_Q7_GROUP_group_before_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_before;

\echo PLAN_Q7_GROUP_group_indexed_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_indexed;

SET LOCAL enable_seqscan=off;

\echo PLAN_Q7_GROUP_group_forced_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM group_forced;

SET LOCAL enable_seqscan=on;

CREATE TEMP VIEW plain_order AS SELECT o_orderkey FROM public.orders
  WHERE o_orderstatus='O' AND o_orderpriority='4-NOT SPECIFIED';

CREATE TEMP VIEW unique_order AS SELECT DISTINCT o_orderkey FROM public.orders
  WHERE o_orderstatus='O' AND o_orderpriority='4-NOT SPECIFIED';

SELECT 'COMPARE_Q8_DISTINCT',(SELECT count(*) FROM plain_order),(SELECT count(*) FROM unique_order),
  (SELECT count(*) FROM (
    (SELECT * FROM plain_order EXCEPT ALL SELECT * FROM unique_order)
    UNION ALL (SELECT * FROM unique_order EXCEPT ALL SELECT * FROM plain_order)
  ) AS differences);

\echo PLAN_Q8_DISTINCT_plain_order_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM plain_order;

\echo PLAN_Q8_DISTINCT_unique_order_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM unique_order;

\echo PLAN_Q8_DISTINCT_unique_order_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM unique_order;

\echo PLAN_Q8_DISTINCT_plain_order_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM plain_order;

\echo PLAN_Q8_DISTINCT_plain_order_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM plain_order;

\echo PLAN_Q8_DISTINCT_unique_order_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM unique_order;

CREATE TEMP VIEW dedupe_union AS SELECT p_partkey FROM public.part UNION SELECT ps_partkey FROM public.partsupp;

CREATE TEMP VIEW keep_union AS SELECT p_partkey FROM public.part UNION ALL SELECT ps_partkey FROM public.partsupp;

SELECT 'COMPARE_Q9_UNION',(SELECT count(*) FROM dedupe_union),(SELECT count(*) FROM keep_union),
  (SELECT count(*) FROM (
    (SELECT * FROM dedupe_union EXCEPT ALL SELECT * FROM keep_union)
    UNION ALL (SELECT * FROM keep_union EXCEPT ALL SELECT * FROM dedupe_union)
  ) AS differences);

\echo PLAN_Q9_UNION_dedupe_union_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM dedupe_union;

\echo PLAN_Q9_UNION_keep_union_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM keep_union;

\echo PLAN_Q9_UNION_keep_union_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM keep_union;

\echo PLAN_Q9_UNION_dedupe_union_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM dedupe_union;

\echo PLAN_Q9_UNION_dedupe_union_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM dedupe_union;

\echo PLAN_Q9_UNION_keep_union_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM keep_union;

SELECT 'UNION_DISTINCT_KEYS',(SELECT count(DISTINCT p_partkey) FROM dedupe_union),
                             (SELECT count(DISTINCT p_partkey) FROM keep_union);

CREATE TEMP VIEW two_tables AS SELECT DISTINCT o.o_custkey FROM public.lineitem l JOIN public.orders o
      ON l.l_orderkey=o.o_orderkey;

CREATE TEMP VIEW three_tables AS SELECT DISTINCT o.o_custkey FROM public.lineitem l JOIN public.orders o
      ON l.l_orderkey=o.o_orderkey JOIN public.part p ON p.p_partkey=l.l_partkey;

SELECT 'COMPARE_Q10_EXTRA',(SELECT count(*) FROM two_tables),(SELECT count(*) FROM three_tables),
  (SELECT count(*) FROM (
    (SELECT * FROM two_tables EXCEPT ALL SELECT * FROM three_tables)
    UNION ALL (SELECT * FROM three_tables EXCEPT ALL SELECT * FROM two_tables)
  ) AS differences);

\echo PLAN_Q10_EXTRA_two_tables_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM two_tables;

\echo PLAN_Q10_EXTRA_three_tables_R1

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM three_tables;

\echo PLAN_Q10_EXTRA_three_tables_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM three_tables;

\echo PLAN_Q10_EXTRA_two_tables_R2

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM two_tables;

\echo PLAN_Q10_EXTRA_two_tables_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM two_tables;

\echo PLAN_Q10_EXTRA_three_tables_R3

EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM three_tables;

SELECT 'CLOSING',current_setting('enable_seqscan');
ROLLBACK;


RESET search_path;
DROP SCHEMA review6_57 CASCADE;
SELECT 'LAB6_SCHEMA_AFTER_CLEANUP',count(*) FROM pg_namespace WHERE nspname='review6_57';

\echo LAB6_DONE
