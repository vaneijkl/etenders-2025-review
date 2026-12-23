# Raw data: eTenders 2025 (trimmed copy)

Source: National Treasury eTenders OCDS open data, 2025 CSV file, from the Open Contracting Partnership data registry: https://data.open-contracting.org/en/publication/143

## Files (in `2025/`)

| File | Rows | Notes |
|---|---|---|
| `main.csv` | 7,214 | One compiled record per tender. Contact details and two free-text columns removed (see below). |
| `awards.csv` | 2,043 | Unchanged from the source file. |
| `awards_suppliers.csv` | 2,043 | Unchanged from the source file. Supplier names are as published. |
| `contracts.csv` | 413 | Unchanged from the source file. |

These four files and the portal amounts below are all that is needed to reproduce the analysis (see the project README).

## Portal amounts (in `portal/`)

`awards_2026-12-23.csv` has 6,380 rows, one per award: `award_id`, `portal_tender_id`, `portal_amount` in rands, `is_deleted` and `created`. It was read on 23 December 2026 from the public awarded-tenders list on https://www.etenders.gov.za/, and covers every award on the tenders in `awards.csv` that could be matched on award ID. `is_deleted` is the portal's own marker; the portal's pages do not show those awards.

2,022 of the rows are awards in `awards.csv`. The other 21 awards in that file are not on the portal's list. For two awards (`57451` and `71390`) only the amount was read, so the other columns are blank. Supplier and contact details in the listing were not saved.

## What was changed

- `main.csv`: the four columns `tender_contactPerson_name`, `tender_contactPerson_email`, `tender_contactPerson_faxNumber` and `tender_contactPerson_telephoneNumber` were removed.
- `main.csv`: the free-text columns `tender_specialConditions` and `tender_briefingSession_venue` were removed. They often held officials' phone numbers and online briefing-meeting IDs, passcodes and links. No query uses them.
- `main.csv`: in the remaining free-text columns, `tender_description` and `tender_deliveryLocation`, email addresses and South African phone numbers were replaced with `[email removed]` and `[phone removed]`. One briefing-meeting ID and passcode in `tender_description` were replaced with `[removed]`. A person's name was replaced with `[name removed]` where it led straight into a removed phone number or email address. The replacements were made by pattern matching, so a few personal details (for example the name of an official who signed a notice) may remain.
- No other value was changed. Tender references (`tender_title`), ids, dates, statuses and all award and contract values are exactly as in the source.
- The analysis gives identical results on this trimmed copy (2,043 awards, 785 with at least one flag).
