-- 04 Flag counts.
-- Expected: 2,043 | 213 | 212 | 413 | 58 | 355 | 18 | 4 | 1 | any 785 (38.4%) | none 1,258 (61.6%).
-- Flags overlap, so they add up to more than 785; any_flag + no_flag must equal 2,043.

SELECT count(*) AS awards,
  count(*) FILTER (WHERE flag_placeholder_value)     AS placeholder,
  count(*) FILTER (WHERE flag_value_ge_1bn)          AS ge_1bn,
  count(*) FILTER (WHERE has_contract)               AS with_contract,
  count(*) FILTER (WHERE flag_contract_zero)         AS contract_zero,
  count(*) FILTER (WHERE flag_contract_mismatch)     AS contract_mismatch,
  count(*) FILTER (WHERE flag_cancelled_tender)      AS cancelled,
  count(*) FILTER (WHERE flag_duplicate_in_tender)   AS duplicates,
  count(*) FILTER (WHERE flag_multi_entity_supplier) AS multi_entity,
  count(*) FILTER (WHERE any_flag)                   AS any_flag,
  count(*) FILTER (WHERE NOT any_flag)               AS no_flag
FROM clean_awards_flagged;
