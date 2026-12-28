SELECT s_suppkey, s_name, s_phone, s_acctbal
FROM public.supplier
WHERE s_acctbal >= ALL (SELECT s_acctbal FROM public.supplier);
