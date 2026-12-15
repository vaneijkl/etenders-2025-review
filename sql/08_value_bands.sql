-- 08 Award value bands: how award values are spread.
-- Upper edges are inclusive: exactly R1,000,000 falls in '100-1m'.
-- Expected: 56 | 161 | 120 | 421 | 527 | 546 | 212.

SELECT CASE WHEN award_value_raw = 0    THEN '0'
            WHEN award_value_raw <= 100 THEN '1-100'
            WHEN award_value_raw <= 1e6 THEN '100-1m'
            WHEN award_value_raw <= 1e7 THEN '1m-10m'
            WHEN award_value_raw <= 1e8 THEN '10m-100m'
            WHEN award_value_raw <  1e9 THEN '100m-1bn'
            ELSE '1bn+' END AS award_value_band,
       count(*) AS awards
FROM clean_awards
GROUP BY 1
ORDER BY min(award_value_raw);
