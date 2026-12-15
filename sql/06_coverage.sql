-- 06 Award coverage by buyer (Item 5).
-- Share of each buyer's tenders that have at least one award record. Overall: 1,987 of 7,214 (27.5%).
-- In DuckDB, / always gives a decimal result, so no * 1.0 is needed.

SELECT buyer_name,
       count(*)                                                   AS tenders,
       count(*) FILTER (WHERE id IN (SELECT main_id FROM stg_awards)) AS tenders_with_award,
       round(tenders_with_award / tenders, 3)                     AS pct_with_award
FROM stg_main
GROUP BY buyer_name
ORDER BY tenders DESC, buyer_name;
