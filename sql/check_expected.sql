-- Check the key numbers in the write-up that come from the data. Run after 01-03 (run_all.sql does this).
-- The portal comparison is checked against the saved copy of the portal amounts. Figures from other outside
-- sources (published circulars, award lists) cannot be checked here.
-- Each line compares an actual value with the expected one. Any mismatch stops the run with an error naming it.

CREATE OR REPLACE TEMP TABLE checks (check_name VARCHAR, actual DOUBLE, expected DOUBLE);

-- Helpers used by several checks below.
-- extra_digits: for each award that is its contract value with digits appended, how many digits were added.
CREATE OR REPLACE TEMP VIEW extra_digits AS
SELECT length(a.value_amount) - length(c.value_amount) AS n,
       substr(a.value_amount, length(c.value_amount) + 1) AS digits
FROM stg_awards a JOIN stg_contracts c ON c.awardID = a.id
WHERE c.value_amount <> '0' AND a.value_amount <> c.value_amount AND starts_with(a.value_amount, c.value_amount);
-- linked: the awards with a non-zero linked contract (the headline population).
CREATE OR REPLACE TEMP VIEW linked AS
SELECT *, award_value_raw / contract_value_raw AS ratio FROM clean_awards WHERE has_contract AND contract_value_raw <> 0;
-- other_mismatch: the linked awards that are not the contract value with digits appended.
-- near_tenth_pct: within 0.1% of 10x, 100x or 115x (100x plus 15% VAT). near_ten_pct: within 10% of 10x or 100x.
CREATE OR REPLACE TEMP VIEW other_mismatch AS
SELECT l.*,
       (abs(ratio / 10 - 1) <= 0.001 OR abs(ratio / 100 - 1) <= 0.001 OR abs(ratio / 115 - 1) <= 0.001) AS near_tenth_pct,
       (abs(ratio / 10 - 1) <= 0.1 OR abs(ratio / 100 - 1) <= 0.1) AS near_ten_pct
FROM linked l
JOIN stg_awards a ON a.id = l.award_id
JOIN stg_contracts c ON c.awardID = l.award_id
WHERE NOT starts_with(a.value_amount, c.value_amount);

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
SELECT 'extra digits: not all zeros', (SELECT count(*) FROM extra_digits WHERE ltrim(digits, '0') <> ''), 145 UNION ALL
SELECT 'other mismatches',       (SELECT count(*) FROM other_mismatch), 76 UNION ALL
SELECT 'other: award below contract', (SELECT count(*) FROM other_mismatch WHERE ratio < 1), 25 UNION ALL
SELECT 'other: award above contract', (SELECT count(*) FROM other_mismatch WHERE ratio > 1), 51 UNION ALL
SELECT 'other: within 0.1% of 10x, 100x or 115x', (SELECT count(*) FROM other_mismatch WHERE near_tenth_pct), 8 UNION ALL
SELECT 'other: within 10% of 10x or 100x', (SELECT count(*) FROM other_mismatch WHERE near_ten_pct AND NOT near_tenth_pct), 12 UNION ALL
SELECT 'other: placeholder award', (SELECT count(*) FROM other_mismatch WHERE flag_placeholder_value), 7 UNION ALL
SELECT 'other: contract of R1',  (SELECT count(*) FROM other_mismatch WHERE contract_value_raw = 1), 2 UNION ALL
SELECT 'other: unexplained',     (SELECT count(*) FROM other_mismatch WHERE NOT near_tenth_pct AND NOT near_ten_pct AND NOT flag_placeholder_value AND contract_value_raw <> 1), 47 UNION ALL
SELECT 'values with a decimal point', (SELECT count(*) FROM stg_awards WHERE value_amount LIKE '%.%') + (SELECT count(*) FROM stg_contracts WHERE value_amount LIKE '%.%'), 0 UNION ALL
-- headline (rounded as reported)
SELECT 'headline: award total (R bn)',    (SELECT round(sum(award_value_raw) / 1e9, 1) FROM linked), 287.0 UNION ALL
SELECT 'headline: contract total (R bn)', (SELECT round(sum(contract_value_raw) / 1e9, 1) FROM linked), 3.8 UNION ALL
SELECT 'headline: median ratio',          (SELECT round(median(award_value_raw / contract_value_raw), 1) FROM linked), 10.0 UNION ALL
SELECT 'largest award (R)',      (SELECT max(award_value_raw) FROM linked), 96464420000 UNION ALL
SELECT 'largest award: ratio',   (SELECT arg_max(ratio, award_value_raw) FROM linked), 10000 UNION ALL
SELECT 'headline without the largest award: ratio of totals', (SELECT round(sum(award_value_raw) / sum(contract_value_raw)) FROM linked WHERE award_value_raw < 96464420000), 50 UNION ALL
-- flags with and without a linked contract
SELECT 'awards without a contract', (SELECT count(*) FROM clean_awards_flagged WHERE NOT has_contract), 1630 UNION ALL
SELECT 'flagged without a contract', (SELECT count(*) FROM clean_awards_flagged WHERE NOT has_contract AND any_flag), 372 UNION ALL
SELECT 'Cape Agulhas: flagged',  (SELECT count(*) FROM clean_awards_flagged WHERE buyer_name = 'Cape Agulhas Municipality' AND any_flag), 36 UNION ALL
SELECT 'Cape Agulhas: linked',   (SELECT count(*) FROM clean_awards WHERE buyer_name = 'Cape Agulhas Municipality' AND has_contract), 35 UNION ALL
-- status and coverage
SELECT 'tenders with an award',  (SELECT count(DISTINCT main_id) FROM stg_awards), 1987 UNION ALL
SELECT 'cancelled tenders',      (SELECT count(*) FROM stg_main WHERE tender_status = 'cancelled'), 1128 UNION ALL
SELECT 'complete tenders with an award', (SELECT count(*) FROM stg_main WHERE tender_status = 'complete' AND id IN (SELECT main_id FROM stg_awards)), 3 UNION ALL
SELECT 'active tenders with an award',   (SELECT count(*) FROM stg_main WHERE tender_status = 'active' AND id IN (SELECT main_id FROM stg_awards)), 1966 UNION ALL
-- concentration
SELECT 'buyers with 25+ awards', (SELECT count(*) FROM (SELECT buyer_name FROM clean_awards WHERE NOT flag_duplicate_in_tender AND NOT flag_cancelled_tender GROUP BY 1 HAVING count(*) >= 25)), 17 UNION ALL
-- comparison with the portal
SELECT 'portal: rows', (SELECT count(*) FROM stg_portal), 6380 UNION ALL
SELECT 'portal: duplicate award ids', (SELECT count(*) - count(DISTINCT award_id) FROM stg_portal), 0 UNION ALL
SELECT 'portal: comparison rows', (SELECT count(*) FROM portal_compare), 2043 UNION ALL
SELECT 'portal: file is 100x portal', (SELECT count(*) FROM portal_compare WHERE portal_result = 'file is 100x portal'), 1015 UNION ALL
SELECT 'portal: file is 10x portal', (SELECT count(*) FROM portal_compare WHERE portal_result = 'file is 10x portal'), 946 UNION ALL
SELECT 'portal: zero in both', (SELECT count(*) FROM portal_compare WHERE portal_result = 'zero in both'), 54 UNION ALL
SELECT 'portal: other difference', (SELECT count(*) FROM portal_compare WHERE portal_result = 'other difference'), 7 UNION ALL
SELECT 'portal: not on the portal list', (SELECT count(*) FROM portal_compare WHERE portal_result = 'not on the portal list'), 21 UNION ALL
SELECT 'portal: same non-zero value in both', (SELECT count(*) FROM portal_compare WHERE award_value_raw > 0 AND award_value_raw * 100 = portal_cents), 0 UNION ALL
SELECT 'portal: 10x cases with a non-zero last cents digit', (SELECT count(*) FROM portal_compare WHERE portal_result = 'file is 10x portal' AND portal_cents % 10 <> 0), 0 UNION ALL
SELECT 'portal: file total of matched awards (R bn)', (SELECT round(sum(award_value_raw) / 1e9, 1) FROM portal_compare WHERE portal_amount IS NOT NULL), 1395.2 UNION ALL
SELECT 'portal: portal total of matched awards (R bn)', (SELECT round(sum(portal_amount) / 1e9, 1) FROM portal_compare), 22.8 UNION ALL
SELECT 'portal: file values of R1bn or more', (SELECT count(*) FROM portal_compare WHERE portal_amount IS NOT NULL AND flag_value_ge_1bn), 210 UNION ALL
SELECT 'portal: portal amounts of R1bn or more', (SELECT count(*) FROM portal_compare WHERE portal_amount >= 1e9), 1 UNION ALL
SELECT 'portal: linked awards compared', (SELECT count(*) FROM portal_compare WHERE portal_amount IS NOT NULL AND contract_value_raw <> 0), 353 UNION ALL
SELECT 'portal: linked award total (R bn)', (SELECT round(sum(portal_amount) / 1e9, 2) FROM portal_compare WHERE portal_amount IS NOT NULL AND contract_value_raw <> 0), 3.92 UNION ALL
SELECT 'portal: linked contract total (R bn)', (SELECT round(sum(contract_value_raw) / 1e9, 2) FROM portal_compare WHERE portal_amount IS NOT NULL AND contract_value_raw <> 0), 3.8 UNION ALL
SELECT 'portal: linked median ratio', (SELECT round(median(portal_amount / contract_value_raw), 2) FROM portal_compare WHERE portal_amount IS NOT NULL AND contract_value_raw <> 0), 1.0 UNION ALL
SELECT 'portal: contract portal amount without its cents', (SELECT count(*) FROM portal_compare WHERE contract_result = 'portal amount without its cents'), 275 UNION ALL
SELECT 'portal: contract exactly R1 apart', (SELECT count(*) FROM portal_compare WHERE contract_result = 'exactly R1 apart'), 5 UNION ALL
SELECT 'portal: contract differs', (SELECT count(*) FROM portal_compare WHERE contract_result = 'differs'), 73 UNION ALL
SELECT 'portal: flagged on file values', (SELECT count(*) FROM portal_compare WHERE portal_amount IS NOT NULL AND any_flag), 766 UNION ALL
SELECT 'portal: flagged on portal amounts', (SELECT count(*) FROM portal_compare WHERE portal_amount IS NOT NULL AND any_flag_portal), 323 UNION ALL
SELECT 'portal: placeholders that remain', (SELECT count(*) FROM portal_compare WHERE portal_cents IN (0, 100, 1000, 10000)), 211 UNION ALL
SELECT 'portal: R96.5bn award, portal amount', (SELECT portal_amount FROM portal_compare WHERE award_value_raw = 96464420000), 964644200 UNION ALL
SELECT 'portal: awards in the file marked deleted', (SELECT count(*) FROM portal_compare WHERE portal_deleted), 112 UNION ALL
SELECT 'portal: awards with unknown status', (SELECT count(*) FROM portal_compare WHERE portal_amount IS NOT NULL AND portal_deleted IS NULL), 2 UNION ALL
SELECT 'portal: contract differs, deleted entry', (SELECT count(*) FROM portal_compare WHERE contract_result = 'differs' AND portal_deleted), 15 UNION ALL
SELECT 'portal: contract differs, live entry', (SELECT count(*) FROM portal_compare WHERE contract_result = 'differs' AND NOT portal_deleted), 58 UNION ALL
SELECT 'portal: linked total without the largest award (R bn)', (SELECT round(sum(portal_amount) / 1e9, 2) FROM portal_compare WHERE contract_value_raw <> 0 AND award_value_raw < 96464420000), 2.95 UNION ALL
SELECT 'portal: tenders matched', (SELECT count(*) FROM portal_tenders), 1964 UNION ALL
SELECT 'portal: tenders where the file has the first award', (SELECT count(*) FROM portal_tenders WHERE first_in_file = first_on_portal), 1964 UNION ALL
SELECT 'portal: tenders with more live awards than the file', (SELECT count(*) FROM portal_tenders WHERE live_on_portal > in_file), 301 UNION ALL
SELECT 'portal: live awards on matched tenders', (SELECT sum(live_on_portal) FROM portal_tenders), 6025;

-- Stop on the first mismatch, naming it.
SELECT CASE WHEN count(*) = 0 THEN 'All ' || (SELECT count(*) FROM checks) || ' checks passed'
            ELSE error('Check failed: ' || string_agg(check_name || ' = ' || actual || ' (expected ' || expected || ')', '; '))
       END AS result
FROM checks
WHERE actual IS DISTINCT FROM expected;
