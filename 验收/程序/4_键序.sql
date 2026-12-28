\set ON_ERROR_STOP on
SET query_dop=1;
SET work_mem='64MB';
CREATE TEMP TABLE same_lines AS SELECT * FROM public.lineitem;
ANALYZE same_lines;
SELECT count(*) AS matched FROM same_lines WHERE l_quantity=24;
BEGIN;
CREATE INDEX tax_first ON same_lines(l_tax,l_quantity,l_extendedprice);
EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM same_lines WHERE l_quantity=24;
DROP INDEX tax_first;
CREATE INDEX qty_first ON same_lines(l_quantity,l_tax,l_extendedprice);
EXPLAIN (ANALYZE, TIMING OFF, BUFFERS) SELECT * FROM same_lines WHERE l_quantity=24;
DROP INDEX qty_first;
ROLLBACK;
