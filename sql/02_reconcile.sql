-- 02 Reconcile the joins.
-- Child tables link to main via main_id (not their own id). Awards link to contracts via contracts.awardID.
-- Every count below should be 0.

SELECT
  (SELECT count(*) FROM stg_awards a ANTI JOIN stg_main m ON a.main_id = m.id)                AS orphan_awards,
  (SELECT count(*) FROM stg_awards_suppliers s ANTI JOIN stg_awards a ON s.awards_id = a.id)  AS orphan_suppliers,
  (SELECT count(*) FROM stg_contracts c ANTI JOIN stg_awards a ON c.awardID = a.id)           AS orphan_contracts,
  (SELECT count(*) - count(DISTINCT id) FROM stg_main)                                        AS duplicate_tender_records;

-- Guard for the numeric casts: a value that fails to cast would silently turn a flag false. Both should be 0.
SELECT
  (SELECT count(*) FROM stg_awards
    WHERE value_amount IS NOT NULL AND TRY_CAST(value_amount AS DOUBLE) IS NULL) AS awards_uncastable,
  (SELECT count(*) FROM stg_contracts
    WHERE value_amount IS NOT NULL AND TRY_CAST(value_amount AS DOUBLE) IS NULL) AS contracts_uncastable;
