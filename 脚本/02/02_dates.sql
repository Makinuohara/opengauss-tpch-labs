BEGIN;
SET LOCAL work_mem='96MB';
CREATE TEMP TABLE dates AS
 SELECT l_orderkey k,l_linenumber n,l_commitdate due,l_receiptdate arrived,
 o_orderdate placed, o_orderpriority priority
 FROM lineitem JOIN orders ON l_orderkey=o_orderkey;
CREATE TEMP TABLE work_dates AS SELECT * FROM dates;
CREATE TEMP VIEW changed_dates AS
 SELECT count(*) AS keys_joined,
 sum(CASE WHEN d.arrived<>w.arrived THEN 1 ELSE 0 END) AS arrival_diff,
 sum(CASE WHEN d.due<>w.due THEN 1 ELSE 0 END) AS due_diff
 FROM dates d JOIN work_dates w USING(k,n);
SAVEPOINT q27;
UPDATE work_dates SET arrived=due WHERE placed>=DATE '2020-01-01';
SELECT 'q27 update' AS step,* FROM changed_dates;
ROLLBACK TO SAVEPOINT q27;
SELECT 'q27 restored' AS step,* FROM changed_dates;
SAVEPOINT q28;
UPDATE work_dates SET due=due + CASE WHEN priority IN
 ('4-NOT SPECIFIED','5-LOW') THEN 2 ELSE 1 END;
SELECT 'q28 update' AS step,* FROM changed_dates;
ROLLBACK TO SAVEPOINT q28;
SELECT 'q28 restored' AS step,* FROM changed_dates;
ROLLBACK;
