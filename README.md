# eTenders 2025: how far can South Africa's published award values be trusted?

A reproducible data-quality review of award records in National Treasury's 2025 eTenders open data, built entirely in DuckDB SQL.

## Key findings

- **The open data dropped the decimal point from almost every award value.** I compared the file with the amounts shown on the eTenders portal itself. Of the 2,022 awards found there, 1,961 (97%) have a value in the file that is exactly 10 or 100 times the portal amount. Another 54 are zero in both, and 7 differ in some other way. No non-zero award has the same value in both places.
- **This explains most of the gap between awards and contracts.** In the file, the 355 awards with a non-zero linked contract total **R287.0 billion** against **R3.8 billion** in contracts, and none matches. On portal amounts, 275 of the 353 found there match their contract once the cents are removed, and 5 more are R1 apart.
- **The file includes awards that were deleted on the portal.** At least 112 of its awards are marked as deleted there. The largest award in the file, R96.5 billion, is one of them: the buyer replaced it two minutes later with one of R9,646,442.00, which matches the contract.
- **The file leaves out awards.** On 301 of the 1,964 tenders matched on the portal, the portal has more live awards than the file. In every matched tender, the file includes the first award entered.
- **38.4% of awards carry at least one data-quality flag** (785 of 2,043): placeholder values, awards of R1 billion or more, contract mismatches, awards on cancelled tenders, and duplicates. This describes the file as published. With portal amounts, the rate falls to 16.0% (323 of the 2,022 awards found there), so more than half of the flags come from the lost decimal point.
- **Only 27.5% of tenders have an award record at all**, and coverage ranges from 0% to 81% between large buyers. Gaps in the data are not gaps in spending.

Each finding is a lead to check at source, not a conclusion about any buyer or supplier. No values are corrected or rescaled, and the write-up names only public bodies.

## Dashboard

A one-page Power BI summary of the file as published, built from [`output/clean_awards.csv`](output/clean_awards.csv). It shows the fault, not corrected values:

![Power BI dashboard: 2,043 awards, 38.4% flagged, R287.0bn in awards against R3.8bn in linked contracts; a histogram of award ÷ contract with tall bars at about 10× and 100×; and the top 15 buyers by flagged awards (16 with ties), split by whether each award has a linked contract](dashboard/eTenders_Results.png)

- **Headline cards:** awards, share flagged, and award vs linked contract value for the 355 awards with a non-zero contract.
- **Histogram:** award ÷ contract on a log scale, one bar per power of ten. The two tall bars, at about 10× and 100×, are the missing decimal point.
- **Flagged awards by buyer**, split by whether the award has a linked contract (gold, "True") or not (blue, "False"), with a buyer filter that updates every visual. This is not a ranking of the worst buyers: every award with a linked contract is flagged, mostly because of the lost decimal point, so buyers that publish their contracts rank higher. Cape Agulhas, at the top, has contracts for 35 of its 36 flagged awards.

The cleaning and flag logic is all in SQL. Power BI only presents the results, so every number on the page can be rebuilt without it. Open [`dashboard/eTenders_Results.pbix`](dashboard/eTenders_Results.pbix) in Power BI Desktop to use the buyer filter.

## Read more

- [**FINDINGS.md**](FINDINGS.md): the full write-up, with six review items, the evidence for each, innocent explanations, and outside checks.
- [**METHOD.md**](METHOD.md): what each SQL step does and the numbers it should return.

## How this was built

This project was built with an AI assistant (Claude, by Anthropic), and I'm saying so up front because working well with AI is part of the skill set, not something to hide.

- **My part:** I directed the analysis. I decided what to look at, questioned results that didn't look right, pushed back when an explanation didn't hold up, and decided what counted as a finding and how it should be worded.
- **The AI's part:** it wrote most of the SQL and the first drafts of the documentation, and ran the queries.
- **How the results are checked:** nothing depends on taking the AI's word for it. The key numbers are asserted by `sql/check_expected.sql` (85 checks, and the run stops if any fails). The award values were compared with the amounts on the eTenders portal, and twelve were also compared with other published figures, some of them from the buyers' own documents. The whole analysis rebuilds from the raw data with one command.

## Reproduce it

You need [DuckDB](https://duckdb.org/) (version 2.0.1 was used). From the repository root:

```bash
duckdb < sql/run_all.sql
```

This stages the raw CSVs, checks the key numbers in the write-up (85 checks; the run stops if any fails), prints each result table, and writes `output/clean_awards.csv`. Every rebuild produces byte-identical output. To keep the tables for exploring, give it a database file:

```bash
duckdb etenders.duckdb < sql/run_all.sql
```

## What's here

```
data/2025/          raw eTenders CSVs (contact details removed; see data/DATA_README.md)
data/portal/        awards shown on the eTenders portal, read on 23 December 2026
sql/01-10_*.sql     one step each: stage, reconcile, clean, flags, digit pattern,
                    coverage, concentration, value bands, export, portal check
sql/check_expected.sql   asserts the key numbers in the write-up
sql/run_all.sql     runs everything in order
output/             clean_awards.csv: one row per award, raw values plus flag columns
dashboard/          Power BI dashboard (.pbix) and a picture of it
FINDINGS.md         the write-up
METHOD.md           the method, step by step
```

## Data

Source: National Treasury eTenders OCDS open data, 2025 CSV file, from the [Open Contracting Partnership data registry](https://data.open-contracting.org/en/publication/143). The dataset covers entities that share data with National Treasury; municipalities and state-owned entities are included only if they share voluntarily. Personal contact details of tender officials were removed from the published copy, and none of the queries uses them.

The portal amounts come from the public awarded-tenders list on [etenders.gov.za](https://www.etenders.gov.za/), matched on award ID. The portal and the open data come from the same system, so the comparison shows that the open data lost the decimal point. It does not prove that every amount entered on the portal is right.
