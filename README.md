# eTenders 2025: how far can South Africa's published award values be trusted?

A reproducible data-quality review of award records in National Treasury's 2025 eTenders open data, built entirely in DuckDB SQL.

## Key findings

- **Award values appear to have lost their decimal point.** For the 355 awards that have a non-zero linked contract, the awards total **R287.0 billion** against **R3.8 billion** in contracts. The median award is 10 times its contract, and 279 awards are the contract figure with extra digits appended, which is what the cents would look like with the decimal point dropped. In 145 of those, the extra digits are not just zeros, so a simple "multiplied by 10 or 100" error would not explain them. One award of R96.5 billion makes up a third of the R287.0 billion; without it, the awards still total about 50 times their contracts. Where published figures could be found, the award equals the published amount with the decimal point removed. This was confirmed against the Department of Health's own contract circular and the City of Cape Town's own award list.
- **38.4% of awards carry at least one data-quality flag** (785 of 2,043): placeholder values, awards of R1 billion or more, contract mismatches, awards on cancelled tenders, and duplicates. All 413 awards with a linked contract are flagged, because none matches its contract, against 22.8% of awards without one. The rate therefore depends partly on whether a contract was published to compare against.
- **Only 27.5% of tenders have an award record at all**, and coverage ranges from 0% to 81% between large buyers. Gaps in the data are not gaps in spending.

Each finding is a lead to check at source, not a conclusion about any buyer or supplier. No values are corrected or rescaled, and the write-up names only public bodies.

## Dashboard

A one-page Power BI summary of the findings, built from [`output/clean_awards.csv`](output/clean_awards.csv):

![Power BI dashboard: 2,043 awards, 38.4% flagged, R287.0bn in awards against R3.8bn in linked contracts; a histogram of award ÷ contract with tall bars at about 10× and 100×; and the top 15 buyers by flagged awards (16 with ties), split by whether each award has a linked contract](dashboard/eTenders_Results.png)

- **Headline cards:** awards, share flagged, and award vs linked contract value for the 355 awards with a non-zero contract.
- **Histogram:** award ÷ contract on a log scale, one bar per power of ten. Two tall bars, at about 10× and 100×, point to the missing decimal point.
- **Flagged awards by buyer**, split by whether the award has a linked contract (gold, "True") or not (blue, "False"), with a buyer filter that updates every visual. This is not a ranking of the worst buyers: every award with a linked contract is flagged, so buyers that publish their contracts rank higher. Cape Agulhas, at the top, has contracts for 35 of its 36 flagged awards.

The cleaning and flag logic is all in SQL. Power BI only presents the results, so every number on the page can be rebuilt without it. Open [`dashboard/eTenders_Results.pbix`](dashboard/eTenders_Results.pbix) in Power BI Desktop to use the buyer filter.

## Read more

- [**FINDINGS.md**](FINDINGS.md): the full write-up, with six review items, the evidence for each, innocent explanations, and outside checks.
- [**METHOD.md**](METHOD.md): what each SQL step does and the numbers it should return.

## How this was built

This project was built with an AI assistant (Claude, by Anthropic), and I'm saying so up front because working well with AI is part of the skill set, not something to hide.

- **My part:** I directed the analysis. I decided what to look at, questioned results that didn't look right, pushed back when an explanation didn't hold up, and decided what counted as a finding and how it should be worded.
- **The AI's part:** it wrote most of the SQL and the first drafts of the documentation, and ran the queries.
- **How the results are checked:** nothing depends on taking the AI's word for it. The key numbers are asserted by `sql/check_expected.sql` (51 checks, and the run stops if any fails). The decimal-point pattern was compared with published figures for twelve awards, some of them from the buyers' own documents. The whole analysis rebuilds from the raw data with one command.

## Reproduce it

You need [DuckDB](https://duckdb.org/) (version 2.0.1 was used). From the repository root:

```bash
duckdb < sql/run_all.sql
```

This stages the raw CSVs, checks the key numbers in the write-up (51 checks; the run stops if any fails), prints each result table, and writes `output/clean_awards.csv`. Every rebuild produces byte-identical output. To keep the tables for exploring, give it a database file:

```bash
duckdb etenders.duckdb < sql/run_all.sql
```

## What's here

```
data/2025/          raw eTenders CSVs (contact details removed; see data/DATA_README.md)
sql/01-09_*.sql     one step each: stage, reconcile, clean, flags, digit pattern,
                    coverage, concentration, value bands, export
sql/check_expected.sql   asserts the key numbers in the write-up
sql/run_all.sql     runs everything in order
output/             clean_awards.csv: one row per award, raw values plus flag columns
dashboard/          Power BI dashboard (.pbix) and a picture of it
FINDINGS.md         the write-up
METHOD.md           the method, step by step
```

## Data

Source: National Treasury eTenders OCDS open data, 2025 CSV file, from the [Open Contracting Partnership data registry](https://data.open-contracting.org/en/publication/143). The dataset covers entities that share data with National Treasury; municipalities and state-owned entities are included only if they share voluntarily. Personal contact details of tender officials were removed from the published copy, and none of the queries uses them.
