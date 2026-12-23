-- Rebuild everything from the raw CSVs. Run from the repository root:
--
--   duckdb < sql/run_all.sql                    (in-memory)
--   duckdb etenders.duckdb < sql/run_all.sql    (keeps the tables in a database file)
--
-- Stops at the first error. The checks run before anything is written, so a bad build writes nothing.

.bail on

.print '== 01 stage'
.read sql/01_stage.sql
.print '== 02 reconcile'
.read sql/02_reconcile.sql
.print '== 03 clean'
.read sql/03_clean.sql
.print '== checks'
.read sql/check_expected.sql
.print '== 04 flag counts'
.read sql/04_flag_counts.sql
.print '== 05 digit pattern and headline'
.read sql/05_digit_pattern.sql
.print '== 06 coverage by buyer'
.read sql/06_coverage.sql
.print '== 07 concentration'
.read sql/07_concentration.sql
.print '== 08 value bands'
.read sql/08_value_bands.sql
.print '== 09 export -> output/clean_awards.csv'
.read sql/09_export.sql
.print '== 10 portal check'
.read sql/10_portal_check.sql
.print '== done'
