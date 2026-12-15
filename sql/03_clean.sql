-- 03 Build the cleaned table and the flagged view.
-- One row per award (2,043). Raw values are kept; flag columns sit beside them. Nothing is rescaled.
-- Supplier names: trimmed; outer brackets removed only when they wrap the whole name, so
-- '(ALL ROUND SERVICES (PTY) LTD.)' -> 'ALL ROUND SERVICES (PTY) LTD.' but '(A) ... - (B)' is kept as published.
-- The pattern reads: '(' then any mix of non-brackets and complete '(...)' pairs, then ')'. If it matches,
-- the name is replaced by what is inside (\1); if not, the name is left as it is.
-- The cleaned name is for display only: flags read the raw name and grouping uses supplier_id.
-- The flags reuse award_value_raw and contract_value_raw, defined earlier in the same SELECT
-- (DuckDB allows this), so each value is converted once.

CREATE OR REPLACE TABLE clean_awards AS
SELECT a.id AS award_id, a.main_id, a.main_ocid AS ocid, m.buyer_id, m.buyer_name,
  m.tender_title AS tender_ref, m.tender_status, m.tender_category, s.id AS supplier_id,
  trim(regexp_replace(trim(s.name), '^\(((?:[^()]|\([^()]*\))*)\)$', '\1')) AS supplier_name_clean,
  TRY_CAST(a.value_amount AS DOUBLE)                                  AS award_value_raw,
  TRY_CAST(c.value_amount AS DOUBLE)                                  AS contract_value_raw,
  COALESCE(award_value_raw IN (0, 1, 10, 100), false)                 AS flag_placeholder_value,
  COALESCE(award_value_raw >= 1e9, false)                             AS flag_value_ge_1bn,
  (c.id IS NOT NULL)                                                  AS has_contract,
  COALESCE(contract_value_raw = 0, false)                             AS flag_contract_zero,
  COALESCE(contract_value_raw <> 0 AND award_value_raw <> contract_value_raw, false) AS flag_contract_mismatch,
  (m.tender_status = 'cancelled')                                     AS flag_cancelled_tender,
  (row_number() OVER (PARTITION BY a.main_id, a.title, a.value_amount
                      ORDER BY a.id) > 1)                             AS flag_duplicate_in_tender,
  COALESCE(s.name LIKE '%MAAA%', false)                               AS flag_multi_entity_supplier
FROM stg_awards a
JOIN stg_main m ON a.main_id = m.id
LEFT JOIN stg_awards_suppliers s ON s.awards_id = a.id
LEFT JOIN stg_contracts c ON c.awardID = a.id;

-- any_flag is true when any of the seven flag_* columns is true (has_contract is not a flag).
CREATE OR REPLACE VIEW clean_awards_flagged AS
SELECT *,
  (flag_placeholder_value OR flag_value_ge_1bn OR flag_contract_zero OR flag_contract_mismatch
   OR flag_cancelled_tender OR flag_duplicate_in_tender OR flag_multi_entity_supplier) AS any_flag
FROM clean_awards;

SELECT count(*) AS clean_awards_rows FROM clean_awards;  -- expected 2,043
