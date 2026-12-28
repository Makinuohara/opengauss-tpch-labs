SELECT o.o_orderkey AS ord, o.o_custkey AS customer,
       l.l_linenumber AS line, l.l_partkey AS part,
       l.l_suppkey AS supplier, l.l_quantity AS qty
FROM public.orders o JOIN public.lineitem l ON o.o_orderkey=l.l_orderkey
WHERE o.o_orderkey=1 ORDER BY l.l_linenumber;
SELECT l_orderkey, COUNT(*) AS lines, SUM(l_quantity) AS units
FROM public.lineitem WHERE l_orderkey=1 GROUP BY l_orderkey;
