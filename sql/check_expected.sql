-- Check every number the write-up relies on. Run after 01-03 (run_all.sql does this).
-- Each line compares an actual value with the expected one. Any mismatch stops the run with an error naming it.

CREATE OR REPLACE TEMP TABLE checks (check_name VARCHAR, actual DOUBLE, expected DOUBLE);

-- Helpers used by several checks below.
-- extra_digits: for each award that is its contract value with digits appended, how many digits were added.
CREATE OR REPLACE TEMP VIEW extra_digits AS
SELECT length(a.value_amount) - length(c.value_amount) AS n
FROM stg_awards a JOIN stg_contracts c ON c.awardID = a.id
WHERE c.value_amount <> '0' AND a.value_amount <> c.value_amount AND starts_with(a.value_amount, c.value_amount);
-- linked: the awards with a non-zero linked contract (the headline population).
CREATE OR REPLACE TEMP VIEW linked AS
SELECT * FROM clean_awards WHERE has_contract AND contract_value_raw <> 0;

INSERT INTO checks
-- row counts and reconciliation
SELECT 'main rows',              (SELECT count(*) FROM stg_main), 7214 UNION ALL
SELECT 'award rows',             (SELECT count(*) FROM stg_awards), 2043 UNION ALL
SELECT 'supplier rows',          (SELECT count(*) FROM stg_awards_suppliers), 2043 UNION ALL
SELECT 'contract rows',          (SELECT count(*) FROM stg_contracts), 413 UNION ALL
SELECT 'clean_awards rows',      (SELECT count(*) FROM clean_awards), 2043 UNION ALL
SELECT 'orphan awards',          (SELECT count(*) FROM stg_awards a ANTI JOIN stg_main m ON a.main_id = m.id), 0 UNION ALL
SELECT 'orphan suppliers',       (SELECT count(*) FROM stg_awards_suppliers s ANTI JOIN stg_awards a ON s.awards_id = a.id), 0 UNION ALL
SELECT 'orphan contracts',       (SELECT count(*) FROM stg_contracts c ANTI JOIN stg_awards a ON c.awardID = a.id), 0 UNION ALL
SELECT 'duplicate tender ids',   (SELECT count(*) - count(DISTINCT id) FROM stg_main), 0 UNION ALL
SELECT 'uncastable award values',    (SELECT count(*) FROM stg_awards WHERE value_amount IS NOT NULL AND TRY_CAST(value_amount AS DOUBLE) IS NULL), 0 UNION ALL
SELECT 'uncastable contract values', (SELECT count(*) FROM stg_contracts WHERE value_amount IS NOT NULL AND TRY_CAST(value_amount AS DOUBLE) IS NULL), 0 UNION ALL
-- flags
SELECT 'flag: placeholder',      (SELECT count(*) FROM clean_awards_flagged WHERE flag_placeholder_value), 213 UNION ALL
SELECT 'flag: R1bn or more',     (SELECT count(*) FROM clean_awards_flagged WHERE flag_value_ge_1bn), 212 UNION ALL
SELECT 'with contract',          (SELECT count(*) FROM clean_awards_flagged WHERE has_contract), 413 UNION ALL
SELECT 'flag: contract zero',    (SELECT count(*) FROM clean_awards_flagged WHERE flag_contract_zero), 58 UNION ALL
SELECT 'flag: contract mismatch',(SELECT count(*) FROM clean_awards_flagged WHERE flag_contract_mismatch), 355 UNION ALL
SELECT 'flag: cancelled tender', (SELECT count(*) FROM clean_awards_flagged WHERE flag_cancelled_tender), 18 UNION ALL
SELECT 'flag: duplicate',        (SELECT count(*) FROM clean_awards_flagged WHERE flag_duplicate_in_tender), 4 UNION ALL
SELECT 'flag: multi-entity',     (SELECT count(*) FROM clean_awards_flagged WHERE flag_multi_entity_supplier), 1 UNION ALL
SELECT 'any flag',               (SELECT count(*) FROM clean_awards_flagged WHERE any_flag), 785 UNION ALL
SELECT 'no flag',                (SELECT count(*) FROM clean_awards_flagged WHERE NOT any_flag), 1258 UNION ALL
SELECT 'contract-linked but unflagged', (SELECT count(*) FROM clean_awards_flagged WHERE has_contract AND NOT any_flag), 0 UNION ALL
-- digit pattern
SELECT 'extra digits: 1',        (SELECT count(*) FROM extra_digits WHERE n = 1), 133 UNION ALL
SELECT 'extra digits: 2',        (SELECT count(*) FROM extra_digits WHERE n = 2), 145 UNION ALL
SELECT 'extra digits: 4',        (SELECT count(*) FROM extra_digits WHERE n = 4), 1 UNION ALL
SELECT 'extra digits: any other', (SELECT count(*) FROM extra_digits WHERE n NOT IN (1, 2, 4)), 0 UNION ALL
SELECT 'values with a decimal point', (SELECT count(*) FROM stg_awards WHERE value_amount LIKE '%.%') + (SELECT count(*) FROM stg_contracts WHERE value_amount LIKE '%.%'), 0 UNION ALL
-- headline (rounded as reported)
SELECT 'headline: award total (R bn)',    (SELECT round(sum(award_value_raw) / 1e9, 1) FROM linked), 287.0 UNION ALL
SELECT 'headline: contract total (R bn)', (SELECT round(sum(contract_value_raw) / 1e9, 1) FROM linked), 3.8 UNION ALL
SELECT 'headline: median ratio',          (SELECT round(median(award_value_raw / contract_value_raw), 1) FROM linked), 10.0 UNION ALL
-- status and coverage
SELECT 'tenders with an award',  (SELECT count(DISTINCT main_id) FROM stg_awards), 1987 UNION ALL
SELECT 'cancelled tenders',      (SELECT count(*) FROM stg_main WHERE tender_status = 'cancelled'), 1128 UNION ALL
SELECT 'complete tenders with an award', (SELECT count(*) FROM stg_main WHERE tender_status = 'complete' AND id IN (SELECT main_id FROM stg_awards)), 3 UNION ALL
SELECT 'active tenders with an award',   (SELECT count(*) FROM stg_main WHERE tender_status = 'active' AND id IN (SELECT main_id FROM stg_awards)), 1966 UNION ALL
-- concentration
SELECT 'buyers with 25+ awards', (SELECT count(*) FROM (SELECT buyer_name FROM clean_awards WHERE NOT flag_duplicate_in_tender AND NOT flag_cancelled_tender GROUP BY 1 HAVING count(*) >= 25)), 17;

-- Stop on the first mismatch, naming it.
SELECT CASE WHEN count(*) = 0 THEN 'All ' || (SELECT count(*) FROM checks) || ' checks passed'
            ELSE error('Check failed: ' || string_agg(check_name || ' = ' || actual || ' (expected ' || expected || ')', '; '))
       END AS result
FROM checks
WHERE actual IS DISTINCT FROM expected;
