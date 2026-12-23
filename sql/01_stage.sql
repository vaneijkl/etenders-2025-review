-- 01 Stage the data as text.
-- Every column is loaded as text, so no type is guessed. Numbers are converted with TRY_CAST later on.

CREATE OR REPLACE TABLE stg_main             AS SELECT * FROM read_csv('data/2025/main.csv',             all_varchar = true);
CREATE OR REPLACE TABLE stg_awards           AS SELECT * FROM read_csv('data/2025/awards.csv',           all_varchar = true);
CREATE OR REPLACE TABLE stg_awards_suppliers AS SELECT * FROM read_csv('data/2025/awards_suppliers.csv', all_varchar = true);
CREATE OR REPLACE TABLE stg_contracts        AS SELECT * FROM read_csv('data/2025/contracts.csv',        all_varchar = true);

-- Awards read from the eTenders portal's awarded-tenders list on 23 December 2026: every award on the tenders
-- in this file, including entries the portal marks as deleted (see data/DATA_README.md).
CREATE OR REPLACE TABLE stg_portal           AS SELECT * FROM read_csv('data/portal/awards_2026-12-23.csv', all_varchar = true);

-- Expected: main 7,214; awards 2,043; awards_suppliers 2,043; contracts 413; portal 6,380.
SELECT 'main' AS t, count(*) AS rows FROM stg_main
UNION ALL SELECT 'awards', count(*) FROM stg_awards
UNION ALL SELECT 'awards_suppliers', count(*) FROM stg_awards_suppliers
UNION ALL SELECT 'contracts', count(*) FROM stg_contracts
UNION ALL SELECT 'portal', count(*) FROM stg_portal;
