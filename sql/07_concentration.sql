-- 07 Supplier concentration (Item 6).
-- Counts awards, not rand values (values are unreliable). Duplicates and cancelled tenders are removed.
-- n = awards per supplier at a buyer. The Herfindahl-Hirschman Index is HHI = 10,000 * sum(n^2) / awards^2,
-- and its floor (every award to a different supplier) is 10,000 / awards.
-- Dividing one by the other, hhi_vs_floor = sum(n^2) / awards.
-- Expected: 17 buyers. Western Cape - Health highest (top supplier 5 of 30, HHI about 2.1x the floor);
-- the other 16 have a top supplier share of 2.2%-8.0% and HHI at most 1.6x the floor.

WITH per_supplier AS (
  SELECT buyer_name, supplier_id, count(*) AS n
  FROM clean_awards
  WHERE NOT flag_duplicate_in_tender AND NOT flag_cancelled_tender
  GROUP BY buyer_name, supplier_id
)
SELECT buyer_name,
       sum(n)                                        AS awards,
       max(n)                                        AS top_supplier_awards,
       round(top_supplier_awards / awards, 3)        AS top_share,
       round(10000 * sum(n * n) / (awards * awards)) AS hhi,
       round(10000 / awards)                         AS hhi_floor,
       round(sum(n * n) / awards, 2)                 AS hhi_vs_floor
FROM per_supplier
GROUP BY buyer_name
HAVING awards >= 25
ORDER BY hhi_vs_floor DESC, buyer_name;
