-- 10 Compare every award with the amount shown on the eTenders portal.
-- The view portal_compare is built in 03_clean.sql. Portal amounts were read on 23 December 2026.

-- How each award's file value relates to its portal amount.
SELECT portal_result, count(*) AS awards FROM portal_compare GROUP BY 1 ORDER BY 2 DESC;

-- The headline again, for the awards that have a portal amount and a non-zero linked contract.
SELECT count(*) AS awards,
       round(sum(award_value_raw) / 1e9, 1)              AS file_total_bn,
       round(sum(portal_amount) / 1e9, 2)                AS portal_total_bn,
       round(sum(contract_value_raw) / 1e9, 2)           AS contract_total_bn,
       median(award_value_raw / contract_value_raw)      AS median_file_ratio,
       round(median(portal_amount / contract_value_raw), 2) AS median_portal_ratio
FROM portal_compare WHERE portal_amount IS NOT NULL AND contract_value_raw <> 0;

-- Portal amount against the linked contract.
SELECT contract_result, count(*) AS awards
FROM portal_compare WHERE contract_result IS NOT NULL GROUP BY 1 ORDER BY 2 DESC;

-- The same flags, recounted with portal amounts, for the awards that have one.
SELECT count(*) AS awards,
       count(*) FILTER (any_flag)        AS flagged_file_values,
       count(*) FILTER (any_flag_portal) AS flagged_portal_amounts
FROM portal_compare WHERE portal_amount IS NOT NULL;

-- Awards in the file that the portal marks as deleted (blank: status not read).
SELECT portal_deleted, count(*) AS awards
FROM portal_compare WHERE portal_amount IS NOT NULL GROUP BY 1 ORDER BY 2 DESC;

-- Tenders where the portal has more live awards than the file, and where the file holds the first award entered.
SELECT count(*) AS tenders,
       count(*) FILTER (live_on_portal > in_file)         AS more_live_on_portal,
       count(*) FILTER (first_in_file = first_on_portal)  AS file_has_first_award
FROM portal_tenders;
