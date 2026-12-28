SELECT 'REGION' AS tpch, count(*) AS rows FROM public.region
UNION ALL SELECT 'NATION',count(*) FROM public.nation
UNION ALL SELECT 'CUSTOMER',count(*) FROM public.customer
UNION ALL SELECT 'ORDERS',count(*) FROM public.orders
UNION ALL SELECT 'LINEITEM',count(*) FROM public.lineitem
UNION ALL SELECT 'PART',count(*) FROM public.part
UNION ALL SELECT 'PARTSUPP',count(*) FROM public.partsupp
UNION ALL SELECT 'SUPPLIER',count(*) FROM public.supplier;
SELECT contype, count(*) FROM pg_constraint WHERE contype IN ('p','f')
AND conrelid IN ('public.region'::regclass,'public.nation'::regclass,
'public.customer'::regclass,'public.orders'::regclass,'public.lineitem'::regclass,
'public.part'::regclass,'public.partsupp'::regclass,'public.supplier'::regclass)
GROUP BY contype ORDER BY 1;
