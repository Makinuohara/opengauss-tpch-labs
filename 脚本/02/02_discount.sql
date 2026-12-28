WITH ref AS (
 SELECT l_discount AS cut FROM lineitem
 WHERE l_orderkey=1 AND l_linenumber=1
)
SELECT cut,
 sum(CASE WHEN l_discount<cut THEN 1 ELSE 0 END) AS lower_rows,
 sum(CASE WHEN l_discount=cut THEN 1 ELSE 0 END) AS equal_rows,
 sum(CASE WHEN l_discount>cut THEN 1 ELSE 0 END) AS higher_rows,
 count(*) AS total
FROM lineitem CROSS JOIN ref GROUP BY cut;
