BEGIN;
CREATE TEMP TABLE pt AS SELECT * FROM public.part;
SAVEPOINT before_insert;
INSERT INTO pt SELECT 202200,p_name,p_mfgr,p_brand,p_type,300,
 p_container,p_retailprice,p_comment FROM public.part WHERE p_partkey=1;
SAVEPOINT added;
DELETE FROM pt WHERE p_partkey=202200;
SELECT count(*) AS after_delete FROM pt WHERE p_partkey=202200;
ROLLBACK TO added;
SELECT p_partkey, p_size FROM pt WHERE p_partkey=202200;
ROLLBACK TO before_insert;
SELECT count(*) AS before_insert FROM pt WHERE p_partkey=202200;
ROLLBACK;
