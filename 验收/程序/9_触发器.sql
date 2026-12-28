BEGIN;
CREATE SCHEMA demo_guard_tpch;
SET LOCAL search_path=demo_guard_tpch,public;
CREATE TABLE cust AS SELECT c_custkey,c_acctbal FROM public.customer
 WHERE c_custkey IN (1,2);
UPDATE cust SET c_acctbal=CASE WHEN c_custkey=1 THEN 49.99 ELSE 50 END;
CREATE TABLE test_order(id int PRIMARY KEY, customer int);
CREATE FUNCTION guard_bal() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE balance numeric(15,2);
BEGIN
 SELECT c_acctbal INTO balance FROM cust WHERE c_custkey=NEW.customer FOR UPDATE;
 IF balance<50 THEN
   RAISE EXCEPTION 'balance below 50' USING ERRCODE='23514';
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER bal BEFORE INSERT ON test_order
 FOR EACH ROW EXECUTE PROCEDURE guard_bal();
SELECT c_custkey,c_acctbal FROM cust ORDER BY 1;
DO $$
BEGIN
 BEGIN
  INSERT INTO test_order VALUES (101,1);
  RAISE EXCEPTION 'expected check_violation';
 EXCEPTION WHEN check_violation THEN
  RAISE NOTICE '49.99  rejected  %  %',SQLSTATE,SQLERRM;
 END;
END $$;
INSERT INTO test_order VALUES (102,2);
SELECT t.id, t.customer,c.c_acctbal FROM test_order t JOIN cust c
 ON c.c_custkey=t.customer;
ROLLBACK;
