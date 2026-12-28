BEGIN;
SET LOCAL work_mem='96MB';
CREATE TEMP TABLE diff (tbl varchar(16), src_rows bigint, src_only bigint, db_only bigint);
CREATE TEMP TABLE z_customer (LIKE public.customer);
\copy z_customer FROM 'customer.txt' WITH DELIMITER '|'
INSERT INTO diff SELECT 'customer',(SELECT count(*) FROM z_customer),
 (SELECT count(*) FROM (SELECT * FROM z_customer EXCEPT ALL SELECT * FROM public.customer) a),
 (SELECT count(*) FROM (SELECT * FROM public.customer EXCEPT ALL SELECT * FROM z_customer) b);
CREATE TEMP TABLE z_lineitem (LIKE public.lineitem);
\copy z_lineitem FROM 'lineitem.txt' WITH DELIMITER '|'
INSERT INTO diff SELECT 'lineitem',(SELECT count(*) FROM z_lineitem),
 (SELECT count(*) FROM (SELECT * FROM z_lineitem EXCEPT ALL SELECT * FROM public.lineitem) a),
 (SELECT count(*) FROM (SELECT * FROM public.lineitem EXCEPT ALL SELECT * FROM z_lineitem) b);
CREATE TEMP TABLE z_nation (LIKE public.nation);
\copy z_nation FROM 'nation.txt' WITH DELIMITER '|'
INSERT INTO diff SELECT 'nation',(SELECT count(*) FROM z_nation),
 (SELECT count(*) FROM (SELECT * FROM z_nation EXCEPT ALL SELECT * FROM public.nation) a),
 (SELECT count(*) FROM (SELECT * FROM public.nation EXCEPT ALL SELECT * FROM z_nation) b);
CREATE TEMP TABLE z_orders (LIKE public.orders);
\copy z_orders FROM 'orders.txt' WITH DELIMITER '|'
INSERT INTO diff SELECT 'orders',(SELECT count(*) FROM z_orders),
 (SELECT count(*) FROM (SELECT * FROM z_orders EXCEPT ALL SELECT * FROM public.orders) a),
 (SELECT count(*) FROM (SELECT * FROM public.orders EXCEPT ALL SELECT * FROM z_orders) b);
CREATE TEMP TABLE z_part (LIKE public.part);
\copy z_part FROM 'part.txt' WITH DELIMITER '|'
INSERT INTO diff SELECT 'part',(SELECT count(*) FROM z_part),
 (SELECT count(*) FROM (SELECT * FROM z_part EXCEPT ALL SELECT * FROM public.part) a),
 (SELECT count(*) FROM (SELECT * FROM public.part EXCEPT ALL SELECT * FROM z_part) b);
CREATE TEMP TABLE z_partsupp (LIKE public.partsupp);
\copy z_partsupp FROM 'partsupp.txt' WITH DELIMITER '|'
INSERT INTO diff SELECT 'partsupp',(SELECT count(*) FROM z_partsupp),
 (SELECT count(*) FROM (SELECT * FROM z_partsupp EXCEPT ALL SELECT * FROM public.partsupp) a),
 (SELECT count(*) FROM (SELECT * FROM public.partsupp EXCEPT ALL SELECT * FROM z_partsupp) b);
CREATE TEMP TABLE z_region (LIKE public.region);
\copy z_region FROM 'region.txt' WITH DELIMITER '|'
INSERT INTO diff SELECT 'region',(SELECT count(*) FROM z_region),
 (SELECT count(*) FROM (SELECT * FROM z_region EXCEPT ALL SELECT * FROM public.region) a),
 (SELECT count(*) FROM (SELECT * FROM public.region EXCEPT ALL SELECT * FROM z_region) b);
CREATE TEMP TABLE z_supplier (LIKE public.supplier);
\copy z_supplier FROM 'supplier.txt' WITH DELIMITER '|'
INSERT INTO diff SELECT 'supplier',(SELECT count(*) FROM z_supplier),
 (SELECT count(*) FROM (SELECT * FROM z_supplier EXCEPT ALL SELECT * FROM public.supplier) a),
 (SELECT count(*) FROM (SELECT * FROM public.supplier EXCEPT ALL SELECT * FROM z_supplier) b);
SELECT * FROM diff ORDER BY src_rows;
SELECT l_orderkey,l_linenumber,l_partkey,l_suppkey,
       l_quantity,l_extendedprice FROM lineitem
ORDER BY 1,2 LIMIT 3;
ROLLBACK;
