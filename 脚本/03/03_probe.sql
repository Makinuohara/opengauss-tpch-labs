BEGIN;
CREATE SCHEMA probe_1227;
SET LOCAL search_path=probe_1227,public;
CREATE TABLE nn AS SELECT * FROM public.nation;
ALTER TABLE nn ADD PRIMARY KEY(n_nationkey);
ALTER TABLE nn ALTER COLUMN n_name SET NOT NULL;
ALTER TABLE nn ADD UNIQUE(n_name);
ALTER TABLE nn ALTER COLUMN n_regionkey SET DEFAULT 0;
ALTER TABLE nn ALTER COLUMN n_regionkey SET NOT NULL;
SELECT count(*) AS rows_before,count(DISTINCT n_nationkey) AS keys,
       count(DISTINCT n_name) AS names FROM nn;
DO $$
BEGIN
 BEGIN
  INSERT INTO nn(n_nationkey,n_name) VALUES(NULL,'NOVEL');
  RAISE EXCEPTION 'expected rejection';
 EXCEPTION WHEN not_null_violation THEN RAISE NOTICE 'NULL_PRIMARY_KEY %', SQLSTATE;
 END;
 BEGIN
  UPDATE nn SET n_nationkey=0 WHERE n_nationkey=1;
  RAISE EXCEPTION 'expected rejection';
 EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'DUPLICATE_UPDATE %', SQLSTATE;
 END;
 BEGIN
  INSERT INTO nn(n_nationkey,n_name,n_regionkey) VALUES(100,'TEST',NULL);
  RAISE EXCEPTION 'expected rejection';
 EXCEPTION WHEN not_null_violation THEN RAISE NOTICE 'EXPLICIT_NULL_REGION %', SQLSTATE;
 END;
END $$;
INSERT INTO nn(n_nationkey,n_name) VALUES (100,'TEST') RETURNING n_nationkey,n_regionkey;
CREATE TABLE rc(LIKE public.region);
ALTER TABLE rc ADD PRIMARY KEY(r_regionkey);
CREATE FUNCTION merge_region() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 UPDATE rc SET r_name=NEW.r_name,r_comment=NEW.r_comment
 WHERE r_regionkey=NEW.r_regionkey;
 IF FOUND THEN RETURN NULL; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER merge_guard BEFORE INSERT ON rc FOR EACH ROW EXECUTE PROCEDURE merge_region();
INSERT INTO rc VALUES(6,'FIRST','v1');
SELECT r_regionkey,trim(r_name) AS name,r_comment,count(*) OVER() AS rows_now FROM rc;
INSERT INTO rc VALUES(6,'SECOND','v2');
SELECT r_regionkey,trim(r_name) AS name,r_comment,count(*) OVER() AS rows_now FROM rc;
CREATE TABLE cc AS SELECT c_custkey,c_acctbal FROM customer WHERE c_custkey IN(1,2);
ALTER TABLE cc ADD PRIMARY KEY(c_custkey);
UPDATE cc SET c_acctbal=CASE WHEN c_custkey=1 THEN 49.99 ELSE 50 END;
CREATE TABLE oc(o_orderkey int PRIMARY KEY,o_custkey int NOT NULL REFERENCES cc(c_custkey));
CREATE FUNCTION balance_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE bal numeric(15,2);
BEGIN
 SELECT c_acctbal INTO bal FROM cc WHERE c_custkey=NEW.o_custkey FOR UPDATE;
 IF bal<50 THEN
   RAISE EXCEPTION 'balance below 50' USING ERRCODE='23514';
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER check_bal BEFORE INSERT ON oc FOR EACH ROW EXECUTE PROCEDURE balance_guard();
DO $$
BEGIN
 BEGIN
  INSERT INTO oc VALUES(101,1);
  RAISE EXCEPTION 'expected rejection';
 EXCEPTION WHEN check_violation THEN RAISE NOTICE 'BALANCE_BELOW_50 %',SQLSTATE;
 END;
END $$;
INSERT INTO oc VALUES(102,2);
SELECT c_custkey,c_acctbal,count(o_orderkey) AS accepted
FROM cc LEFT JOIN oc ON c_custkey=o_custkey GROUP BY 1,2 ORDER BY 1;
ROLLBACK;
SELECT count(*) AS schemas_left FROM pg_namespace WHERE nspname='probe_1227';
