-- 09 Export the cleaned table (with any_flag) to CSV.
-- Sorted by award_id so every rebuild writes an identical file. Without ORDER BY, DuckDB writes rows in
-- whatever order its parallel threads finish: same content, but the row order can change between runs.

COPY (SELECT * FROM clean_awards_flagged ORDER BY CAST(award_id AS BIGINT))
  TO 'output/clean_awards.csv' (HEADER);
