\set ON_ERROR_STOP on
\timing on
BEGIN;
CREATE SCHEMA lab3;
SET LOCAL search_path TO lab3, public;

-- 创建时声明实体约束，再用 ALTER TABLE 补充业务约束和外键。
CREATE TABLE region_copy (
  r_regionkey integer PRIMARY KEY, r_name char(25) NOT NULL, r_comment varchar(152)
);
CREATE TABLE nation_copy AS SELECT * FROM nation;
ALTER TABLE nation_copy ADD CONSTRAINT nation_copy_pk PRIMARY KEY(n_nationkey);
ALTER TABLE nation_copy ALTER COLUMN n_name SET NOT NULL;
ALTER TABLE nation_copy ADD CONSTRAINT nation_copy_name_uk UNIQUE(n_name);
ALTER TABLE nation_copy ALTER COLUMN n_regionkey SET NOT NULL;
ALTER TABLE nation_copy ALTER COLUMN n_regionkey SET DEFAULT 0;
ALTER TABLE nation_copy ADD CONSTRAINT nation_copy_key_ck CHECK (n_nationkey>=0);
INSERT INTO region_copy SELECT * FROM region;
SELECT count(*) AS original_orphans FROM nation_copy n
WHERE NOT EXISTS(SELECT 1 FROM region_copy r WHERE r.r_regionkey=n.n_regionkey);
ALTER TABLE nation_copy ADD CONSTRAINT nation_copy_region_fk
FOREIGN KEY(n_regionkey) REFERENCES region_copy(r_regionkey) ON UPDATE NO ACTION ON DELETE NO ACTION;

-- 子块仅捕获预期 SQLSTATE。意外通过或其他错误会中止脚本。
DO $$
BEGIN
  BEGIN
    INSERT INTO nation_copy VALUES(0,'LAB DUP KEY',0,NULL);
    RAISE EXCEPTION 'duplicate primary key unexpectedly accepted';
  EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'PK_DUPLICATE % %', SQLSTATE, SQLERRM;
  END;
  BEGIN
    INSERT INTO nation_copy VALUES(999,'ALGERIA',0,NULL);
    RAISE EXCEPTION 'duplicate candidate key unexpectedly accepted';
  EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'UNIQUE_DUPLICATE % %', SQLSTATE, SQLERRM;
  END;
  BEGIN
    INSERT INTO nation_copy VALUES(999,NULL,0,NULL);
    RAISE EXCEPTION 'NULL name unexpectedly accepted';
  EXCEPTION WHEN not_null_violation THEN RAISE NOTICE 'NOT_NULL % %', SQLSTATE, SQLERRM;
  END;
  BEGIN
    INSERT INTO nation_copy VALUES(-1,'LAB BAD KEY',0,NULL);
    RAISE EXCEPTION 'negative key unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'CHECK_NEGATIVE % %', SQLSTATE, SQLERRM;
  END;
  BEGIN
    INSERT INTO nation_copy VALUES(999,'LAB BAD REGION',999,NULL);
    RAISE EXCEPTION 'missing parent unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN RAISE NOTICE 'FK_CHILD_INSERT % %', SQLSTATE, SQLERRM;
  END;
  BEGIN
    UPDATE nation_copy SET n_regionkey=999 WHERE n_nationkey=0;
    RAISE EXCEPTION 'invalid child update unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN RAISE NOTICE 'FK_CHILD_UPDATE % %', SQLSTATE, SQLERRM;
  END;
  BEGIN
    DELETE FROM region_copy WHERE r_regionkey=0;
    RAISE EXCEPTION 'referenced parent deletion unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN RAISE NOTICE 'FK_PARENT_DELETE % %', SQLSTATE, SQLERRM;
  END;
  BEGIN
    UPDATE region_copy SET r_regionkey=999 WHERE r_regionkey=0;
    RAISE EXCEPTION 'referenced parent key update unexpectedly accepted';
  EXCEPTION WHEN foreign_key_violation THEN RAISE NOTICE 'FK_PARENT_UPDATE % %', SQLSTATE, SQLERRM;
  END;
END $$;

INSERT INTO nation_copy(n_nationkey,n_name) VALUES(999,'LAB DEFAULT')
RETURNING n_nationkey,n_name,n_regionkey,n_comment IS NULL AS optional_comment_is_null;
UPDATE nation_copy SET n_regionkey=1 WHERE n_nationkey=999 RETURNING n_nationkey,n_regionkey;
INSERT INTO region_copy VALUES(999,'LAB FREE REGION',NULL) RETURNING r_regionkey;
UPDATE region_copy SET r_regionkey=998 WHERE r_regionkey=999 RETURNING r_regionkey;
DELETE FROM region_copy WHERE r_regionkey=998 RETURNING r_regionkey;
DELETE FROM nation_copy WHERE n_nationkey=999 RETURNING n_nationkey;
SELECT count(*) AS nations_remaining FROM nation_copy;
SELECT count(*) AS regions_remaining FROM region_copy;

\echo FD_BRAND_MANUFACTURER
SELECT count(*) AS brands,max(manufacturer_count) AS max_manufacturers
FROM (SELECT p_brand,count(DISTINCT p_mfgr) AS manufacturer_count FROM part GROUP BY p_brand) AS counts;
SELECT p_brand,count(DISTINCT p_mfgr) AS manufacturer_count
FROM part GROUP BY p_brand HAVING count(DISTINCT p_mfgr)>1;
\echo FD_SIZE_BRAND_COUNTEREXAMPLE
SELECT p_size,count(DISTINCT p_brand) AS brand_count
FROM part GROUP BY p_size HAVING count(DISTINCT p_brand)>1 ORDER BY p_size LIMIT 4;
SELECT min(p_partkey) AS example_partkey,p_brand FROM part WHERE p_size=7
GROUP BY p_brand ORDER BY example_partkey LIMIT 2;

CREATE TABLE lineitem_copy (LIKE lineitem INCLUDING CONSTRAINTS);
ALTER TABLE lineitem_copy ADD CONSTRAINT lineitem_copy_pk PRIMARY KEY(l_orderkey,l_linenumber);
CREATE FUNCTION check_shipping_date() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.l_shipdate>=NEW.l_commitdate OR NEW.l_shipdate>=NEW.l_receiptdate THEN
    RAISE EXCEPTION 'ship date must precede commit date and receipt date' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER shipping_date_guard BEFORE INSERT OR UPDATE OF l_shipdate ON lineitem_copy
FOR EACH ROW EXECUTE PROCEDURE check_shipping_date();

INSERT INTO lineitem_copy
SELECT l_orderkey,l_partkey,l_suppkey,l_linenumber,l_quantity,l_extendedprice,
       l_discount,l_tax,l_returnflag,l_linestatus,DATE '2020-01-02',DATE '2020-01-04',
       DATE '2020-01-05',l_shipinstruct,l_shipmode,l_comment
FROM lineitem WHERE l_orderkey=1 AND l_linenumber=1
RETURNING l_orderkey,l_linenumber,l_shipdate,l_commitdate,l_receiptdate;
DO $$
BEGIN
  BEGIN
    INSERT INTO lineitem_copy
    SELECT l_orderkey,l_partkey,l_suppkey,99,l_quantity,l_extendedprice,
           l_discount,l_tax,l_returnflag,l_linestatus,DATE '2020-01-04',
           l_commitdate,l_receiptdate,l_shipinstruct,l_shipmode,l_comment
    FROM lineitem_copy WHERE l_orderkey=1 AND l_linenumber=1;
    RAISE EXCEPTION 'invalid ship-date insert unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'TRIGGER_DATE_INSERT % %', SQLSTATE, SQLERRM;
  END;
  BEGIN
    UPDATE lineitem_copy SET l_shipdate=DATE '2020-01-06' WHERE l_orderkey=1 AND l_linenumber=1;
    RAISE EXCEPTION 'invalid ship-date update unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'TRIGGER_DATE_UPDATE % %', SQLSTATE, SQLERRM;
  END;
END $$;
SELECT count(*) AS invalid_insert_visible FROM lineitem_copy WHERE l_linenumber=99;
SELECT l_shipdate AS after_rejected_update FROM lineitem_copy WHERE l_orderkey=1 AND l_linenumber=1;
UPDATE lineitem_copy SET l_shipdate=DATE '2020-01-03' WHERE l_orderkey=1 AND l_linenumber=1
RETURNING l_orderkey,l_linenumber,l_shipdate;
SELECT tgname FROM pg_trigger WHERE tgrelid='lab3.lineitem_copy'::regclass AND NOT tgisinternal;
ROLLBACK;
SELECT count(*) AS experimental_schema_after_rollback FROM pg_namespace WHERE nspname='lab3';
