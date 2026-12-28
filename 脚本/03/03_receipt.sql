BEGIN;
CREATE SCHEMA dguard_1227;
SET LOCAL search_path=dguard_1227,public;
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

UPDATE lineitem_copy SET l_receiptdate=DATE '2020-01-03';
DO $$
BEGIN
  BEGIN
    UPDATE lineitem_copy SET l_shipdate=DATE '2020-01-03';
    RAISE EXCEPTION 'unexpected success';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'EQUAL_RECEIPT_DATE %', SQLSTATE;
  END;
END $$;
SELECT l_shipdate,l_commitdate,l_receiptdate FROM lineitem_copy;
ROLLBACK;
