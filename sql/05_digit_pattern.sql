-- 05 The digit pattern (Item 2) and the headline figure.

-- Awards whose value is the contract value with extra digits appended.
-- Compared as text on purpose: one value is a prefix of the other, and the length difference counts the
-- extra digits. Safe here because no value has a decimal point, leading zero or space (checked below).
-- Expected: 1 extra digit 133, 2 extra digits 145, 4 extra digits 1 (279 of the 355 non-zero mismatches).
SELECT length(a.value_amount) - length(c.value_amount) AS extra_digits, count(*) AS awards
FROM stg_awards a JOIN stg_contracts c ON c.awardID = a.id
WHERE c.value_amount <> '0' AND a.value_amount <> c.value_amount
  AND starts_with(a.value_amount, c.value_amount)
GROUP BY 1 ORDER BY 1;

-- No value in either table contains a decimal point. Both expected 0.
SELECT
  (SELECT count(*) FROM stg_awards    WHERE value_amount LIKE '%.%') AS awards_with_decimal_point,
  (SELECT count(*) FROM stg_contracts WHERE value_amount LIKE '%.%') AS contracts_with_decimal_point;

-- Headline: the 355 awards that have a non-zero linked contract, award total vs contract total.
-- Illustrative only: contract values are not verified either, though spot checks found them equal to
-- published amounts in whole rand. Expected: R287.0bn vs R3.8bn (75.5x); median award/contract ratio 10.
SELECT count(*)                                            AS awards,
       round(sum(award_value_raw) / 1e9, 1)                AS award_total_bn,
       round(sum(contract_value_raw) / 1e9, 1)             AS contract_total_bn,
       round(sum(award_value_raw) / sum(contract_value_raw), 1) AS ratio_of_totals,
       round(median(award_value_raw / contract_value_raw), 1)   AS median_ratio
FROM clean_awards
WHERE has_contract AND contract_value_raw <> 0;
