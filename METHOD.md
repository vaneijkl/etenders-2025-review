# Method

Everything is plain SQL run in [DuckDB](https://duckdb.org/) (version 2.0.1 was used). Each step is one file in [`sql/`](sql/), and [`sql/run_all.sql`](sql/run_all.sql) runs them in order. The queries live only in those files; this page explains what each one does and what it should return.

```bash
duckdb < sql/run_all.sql
```

Run it from the repository root. It stops at the first error, and [`sql/check_expected.sql`](sql/check_expected.sql) runs before anything is written, so a build that does not match the numbers below writes no output.

## Inputs

- **Source:** National Treasury eTenders OCDS open data, 2025 CSV file, from the [Open Contracting Partnership data registry](https://data.open-contracting.org/en/publication/143).
- **Files used**, in [`data/2025/`](data/2025/): `main.csv`, `awards.csv`, `awards_suppliers.csv`, `contracts.csv`.
- Contact details (names, email addresses and phone numbers) are held in the source. None of the queries selects them. [`data/DATA_README.md`](data/DATA_README.md) explains how the published copy was prepared: the four contact columns and two unused free-text columns were removed from `main.csv`, and email addresses, phone numbers and one meeting passcode in the remaining free text were replaced with placeholders. Nothing else was changed.

## Steps

### 1. Stage the data as text — [`01_stage.sql`](sql/01_stage.sql)

Every column is loaded as text (`all_varchar = true`), so DuckDB guesses no types. Numbers are converted later with `TRY_CAST`.

Expected rows: main 7,214 · awards 2,043 · awards_suppliers 2,043 · contracts 413.

### 2. Reconcile the joins — [`02_reconcile.sql`](sql/02_reconcile.sql)

Child tables link to `main` via `main_id`, not their own `id`. Awards link to contracts via `contracts.awardID`. Orphan awards, orphan suppliers, orphan contracts and duplicate tender ids should all be 0. Each award has exactly one supplier row, so joining suppliers adds no rows.

The same file guards the numeric casts. A value that fails to cast becomes `NULL`, which would silently turn a flag false, so the count of uncastable values must be 0 in both tables.

### 3. Build the cleaned table — [`03_clean.sql`](sql/03_clean.sql)

`clean_awards` has one row per award (2,043). Raw values stay in `award_value_raw` and `contract_value_raw`, with flag columns beside them. Nothing is rescaled.

- **Value flags compare numbers, not text.** `'0'`, `'0.0'` and `'0.00'` all count as zero. In this file text and numeric comparison agree (58 zeros, 355 mismatches), because no value has a decimal point, leading zero or space.
- **Supplier names** are trimmed. Outer brackets are removed only when they wrap the whole name: `(EXAMPLE TRADING (PTY) LTD.)` becomes `EXAMPLE TRADING (PTY) LTD.`, but a name listing several bracketed companies, such as `(A) … - (B)`, is kept as published. The cleaned name is for display only: flags read the raw name and grouping uses `supplier_id`.
- **`DOUBLE`** stores every value here exactly: the largest is under R100 billion, far below 2<sup>53</sup>.
- **`any_flag`**, in the view `clean_awards_flagged`, is true when any of the seven `flag_*` columns is true. `has_contract` is not a flag.

### 4. Flag counts — [`04_flag_counts.sql`](sql/04_flag_counts.sql)

| Check | Expected |
|---|---:|
| Awards | 2,043 |
| Placeholder (0, 1, 10, 100) | 213 |
| R1bn or more | 212 |
| With contract | 413 |
| Contract zero | 58 |
| Contract mismatch | 355 |
| Cancelled tender | 18 |
| Duplicate | 4 |
| Multi-entity | 1 |
| **any_flag** | **785 (38.4%)** |
| no_flag | 1,258 (61.6%) |

The flags overlap, so they add up to more than 785. `any_flag` + `no_flag` must equal 2,043.

### 5. The digit pattern and the headline — [`05_digit_pattern.sql`](sql/05_digit_pattern.sql)

This finds awards whose value is the contract value with extra digits appended. The values are compared as **text on purpose**: one value is a prefix of the other, and the difference in length counts the extra digits, which a numeric comparison would hide. That is safe only because no value has a decimal point, leading zero or space, which the same file checks (both counts 0).

Expected: 1 extra digit 133 · 2 extra digits 145 · 4 extra digits 1 (279 of the 355 non-zero mismatches). In 145 of the 279, the added digits are not all zeros. The same check is in [`check_expected.sql`](sql/check_expected.sql).

The same file computes the headline. For the 355 awards with a non-zero linked contract, awards total **R287.0 billion** against **R3.8 billion** in contracts (75.5×), and the median award is 10.0× its contract. This is illustrative: contract values are not verified either, though in every spot check a linked contract matched the published amount in whole rand.

### 6. Coverage by buyer — [`06_coverage.sql`](sql/06_coverage.sql)

The share of each buyer's tenders that have at least one award record. Overall, 1,987 of 7,214 tenders (27.5%).

### 7. Supplier concentration — [`07_concentration.sql`](sql/07_concentration.sql)

Counts awards, not rand values, because the values are unreliable. Duplicates and cancelled tenders are removed. The Herfindahl–Hirschman Index (HHI) is compared with its floor, 10,000 divided by the number of awards (the value if every award went to a different supplier). Dividing the HHI by its floor simplifies to the sum of each supplier's award count squared, divided by the number of awards, which is how the query computes `hhi_vs_floor`.

Expected: 17 buyers with 25 or more awards. Western Cape - Health is highest: its top supplier has 5 of 30 awards, and its HHI is about 2.1 times the floor. The other 16 have a top supplier holding 2.2%–8.0% of awards, and an HHI of at most 1.6 times the floor.

### 8. Value bands — [`08_value_bands.sql`](sql/08_value_bands.sql)

Counts awards in value bands, to show how award values are spread. Upper edges are inclusive: exactly R1,000,000 falls in `100-1m`. Expected: 56 · 161 · 120 · 421 · 527 · 546 · 212.

### 9. Export — [`09_export.sql`](sql/09_export.sql)

Writes [`output/clean_awards.csv`](output/clean_awards.csv) from `clean_awards_flagged`, so it includes the `any_flag` column. Rows are sorted by `award_id`, so every rebuild writes an identical file. Without the `ORDER BY`, DuckDB writes rows in whatever order its parallel threads finish: the content is the same, but the row order can change between runs.

## Known limits

- The file has no award date, so a financial-year cut is not possible. The tender start date (`date`) is used for all 7,214 records.
- Only 413 of the 2,043 awards (20.2%) have a linked contract, so only these can be tested against a contract value.
- Award values cannot be taken at face value, so no ranking or total in this work uses them, apart from the clearly labelled headline comparison in step 5.
- `tender_status` has no simple open/closed meaning: `active` indicates that a tender has received an award.
- Coverage is uneven between buyers, so comparisons between buyers reflect reporting as much as buying.
- The award `description` field holds supplier classifications (EME, QSE, GEN and so on), not descriptions.
- The multi-entity flag only detects CSD numbers (`MAAA`), so it under-counts joint ventures and consortia.
