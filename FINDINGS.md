# eTenders 2025 Awards: Data Quality and Review Items

## Summary

Of the 7,214 tenders in the 2025 National Treasury eTenders Open Contracting Data Standard (OCDS) file, only 27.5% (1,987) have an award record. Of these awards, 38.4% (785 out of 2,043) trigger at least one data quality flag. Almost every award value in the file has lost its decimal point: of the 2,022 awards that could be compared with the eTenders portal, 1,961 (97%) are exactly 10 or 100 times the amount shown there (see [Comparison with the eTenders portal](#comparison-with-the-etenders-portal)). With portal amounts, the flag rate falls to 16.0%. The file also includes at least 112 awards that are deleted on the portal, and leaves out awards on many tenders that have several. Raw rand values are therefore flagged rather than corrected or ranked.

## Data and scope

Every finding below describes a partial slice of South African public procurement.

| Item | Count |
|---|---:|
| Tenders (one compiled record each) | 7,214 |
| Awards (one supplier each) | 2,043 |
| Tenders with at least one award | 1,987 |
| Contracts linked to an award | 413 |

**Source:** National Treasury eTenders OCDS Open Data 2025 CSV file from the [Open Contracting Partnership Data Registry](https://data.open-contracting.org/en/publication/143). The multi-table dataset (`main`, `awards`, `awards_suppliers`, `contracts`, `parties`, `tender_tenderers` and `documents`) links child records to `main` via `main_id`.

**What "2025" means:** The date field equals the tender start date across all 7,214 records, meaning "2025" reflects when the tender started, rather than when it was awarded. Associated awards and contracts extend into 2026 (contract signing dates reach at least September 2026), and because there is no award date field, a financial-year cut is not possible.

**Coverage:** The publisher notes that the dataset is not a complete record of South African procurement. It reflects entities sharing data with National Treasury and excludes municipal governments and state-owned entities unless shared voluntarily, with award publishing varying sharply by buyer (see [Item 5](#item-5-award-data-is-published-very-unevenly-across-buyers)).

**Status field:** In this file, `active` marks tenders that have been awarded (1,966 out of 1,971), whereas only three out of 4,100 `complete` tenders have been awarded. Therefore, the status field cannot be used to determine whether a tender is still open.

**Personal information and the shared data:** The source includes contact details (names, email addresses, telephone and fax numbers) for tender officials in dedicated columns and free-text fields, none of which are used here. In the published raw data copy, the four contact columns and two unused free-text columns (special conditions and briefing venue, which also held online meeting passcodes) were removed from `main`, email addresses, South African phone numbers and the names beside them in the remaining free text were replaced with placeholders, and only the four needed tables were included.

## Reconciliation and method

All CSVs were loaded into DuckDB as text (`all_varchar = true`) with no type inference, and numeric casts use `TRY_CAST` with cast failures counted rather than dropped. All 7,214 tender records are tagged `compiled` once each, so no latest-release deduplication was required. Raw values are kept alongside boolean flag columns with no rescaling or edits; supplier names are trimmed and bracket-wrapped names are stripped for display while grouping by `supplier_id`, and contact details are excluded throughout.

| Check | Result |
|---|---|
| Tender records vs distinct tenders | 7,214 vs 7,214 |
| Orphan rows (awards, suppliers, contracts, supplier-to-award, contract-to-award) | 0 in each |
| Cleaned table rows vs awards | 2,043 vs 2,043, so the joins add no rows |
| Placeholder values (0, 1, 10, 100) | 213 flagged (56 + 5 + 99 + 53 counted separately) |
| Awards of R1 billion or more | 212 flagged (from the value distribution query) |
| Contract problems | 413 linked (58 zero value + 355 differing from the award) |
| Awards on cancelled tenders | 18 flagged (18 tenders with an award in the status cut) |

## Data quality findings

Across all 2,043 awards, 785 (38.4%) carry at least one flag, meaning raw award amounts cannot be taken at face value. These counts describe the file as published; the same flags are recounted with portal amounts [below](#what-the-flags-look-like-with-portal-amounts). Because individual flags overlap, row counts below sum to more than 785.

| Flag | Awards | Share of 2,043 | Reading |
|---|---:|---:|---|
| Placeholder value (0, 1, 10 or 100) | 213 | 10.4% | Likely stand-ins rather than actual prices |
| Value of R1 billion or more | 212 | 10.4% | Almost all caused by the lost decimal point: of the 210 found on the portal, one is R1 billion or more there |
| Linked contract differs from award | 355 | 17.4% | Mostly the lost decimal point; 73 still differ by more than R1 on portal amounts, 15 of them deleted awards (Item 2) |
| Linked contract has zero value | 58 | 2.8% | Contract value missing or not entered |
| On a cancelled tender | 18 | 0.9% | Awarded before cancellation, or tender status not updated |
| Possible duplicate (same tender, supplier title and value) | 4 | 0.2% | On `HP08-2026SSP`, the buyer entered the list twice (Item 3) |
| Supplier record naming multiple entities | 1 | under 0.1% | Supplier record listing several CSD numbers; about 15 further awards name a JV or consortium without this marker |
| **Any flag** | **785** | **38.4%** | |
| No flag raised | 1,258 | 61.6% | See note below |

**Reading the unflagged group:** Because all 413 awards with a linked contract are already flagged, the 1,258 unflagged awards are strictly those with no linked contract to compare against. "No flag" simply means none of these checks fired, not that a value is accurate, and most unflagged values have lost their decimal point too. The flag rate is 100% (413 of 413) with a linked contract and 22.8% (372 of 1,630) without one, so comparing flag counts between buyers partly measures who publishes contracts.

### Comparison with the eTenders portal

The portal's public awarded-tenders list uses the same award IDs as the open data. Its amounts were read on 23 December 2026 and matched to the file on award ID.

| Result | Awards |
|---|---:|
| File value is exactly 100 times the portal amount | 1,015 |
| File value is exactly 10 times the portal amount | 946 |
| Zero in both | 54 |
| Some other difference | 7 |
| Not on the portal's awarded list (18 are on cancelled tenders) | 21 |

For example, award `42288` is `R194 254,70` on the portal and `1942547` in the file. No non-zero award has the same value in both places. All 946 of the 10× cases have a zero as the last cents digit, which fits the decimal point being removed after a trailing zero was dropped. Another 331 awards with a trailing zero are 100× instead, so the zero was not always dropped.

The 2,022 matched awards total R1,395.2 billion in the file and R22.8 billion on the portal.

**The seven other differences:** Five Justice awards have a value in the file but R0,00 on the portal, one Justice award is 0 in the file but R20,946,780.65 on the portal, and one Free State - Public Works award is 97 in the file and R0,10 on the portal.

**Where the point was lost:** National Treasury's OCDS API returned the same value without the decimal point for the one award checked against it on 23 December 2026 (`42288`), so the fault is already in the source data for that award, not only in the CSV file.

**Deleted awards:** The portal's data marks some awards as deleted, and its pages do not show them. At least 112 of the 2,022 matched awards are marked this way (two could not be checked), including 15 of the 210 matched awards of R1 billion or more. The open data gives no sign of this: every award in the file has the status `active`.

**Missing awards:** The file holds more than one award for only 42 tenders. On the portal, 301 of the 1,964 matched tenders have more live awards than the file does. In all 1,964, the file includes the first award entered, even where that entry was later deleted. The matched tenders have 6,025 live awards on the portal and 2,020 awards in the file, although one tender alone accounts for 1,563 of the portal's. Why the file holds these awards and not the others is not known.

**Limits:** The portal and the open data come from the same system. The comparison shows that the open data lost the decimal point; it does not prove that the amounts entered on the portal are right (for example, all 12 live awards on City of Cape Town tender `168S/2024/25` show the same R530,000,000.00). The portal is live, so its amounts may have changed since the open data was exported.

### What the flags look like with portal amounts

For the 2,022 awards found on the portal, 766 (37.9%) are flagged on the file's values and 323 (16.0%) on portal amounts. The recount uses the same rules, except that a contract within R1 of the portal amount counts as a match.

| Flag | File values | Portal amounts |
|---|---:|---:|
| Placeholder value (0, 1, 10 or 100) | 212 | 211 |
| Value of R1 billion or more | 210 | 1 |
| Linked contract differs from award | 353 | 73 |
| Linked contract has zero value | 57 | 57 |
| **Any flag** | **766** | **323** |

The other flags do not depend on the decimal point. Both columns include the awards marked as deleted.

### Other observations

- Tender `value` is `0` across all 7,214 records, providing no usable estimated value in `main`.
- None of the values in `awards` (2,043) or `contracts` (413) contains a decimal point, although the portal shows award amounts with cents.
- Supplier name hygiene shows 33 bracket-wrapped names, 125 with stray spaces, 1 blank, and 9 normalised names appearing under multiple supplier IDs (1,694 supplier IDs vs. 1,723 raw names, 1,698 trimmed names and 1,693 names after bracket stripping).
- New tenders drop to 121 in December compared with 415–857 in every other month, which could reflect seasonality or a publishing lag.
- In 2,041 of the 2,043 award records (the other 2 are blank), `award_description` holds supplier classification values rather than descriptions (EME 1,546, GEN 261 and QSE 188, plus smaller categories such as "Private Company" and "Large Enterprise"), and the award title equals the supplier name in all 2,043 records.
- The registry's own dataset notes (data registry page, last reviewed July 2024) list empty fields, placeholder values, and occasional duplicate releases as known issues.

## Review items

Each item below is a lead to inspect at source, not a conclusion about any buyer or supplier, and names only public bodies rather than private suppliers.

### Item 1: R96.5 billion award that was deleted on the portal

**What stood out:** The largest award in the file, R96,464,420,000 for Gauteng - Agriculture and Rural Development tender `GT/GDENV/058/2025`, sits beside a linked contract of R9,646,442 (an exact 10,000× ratio). It makes up a third of the R287.0 billion total for awards with a non-zero linked contract; without it, those awards still total about 50 times their contracts.

**What the portal shows:** This award was a data-entry mistake that the buyer corrected. The portal's data has two awards for the tender, both created on 6 March 2026:

| Award ID | Created | Amount | Status |
|---|---|---:|---|
| 62910 | 13:01 | R964,644,200.00 | Deleted |
| 62911 | 13:03 | R9,646,442.00 | Live, and equal to the contract |

The first amount looks like the second typed without its decimal point. The open data kept the deleted award, removed the decimal point again to give R96,464,420,000, and left out the corrected award.

**How it was detected:** Ranking awards by value, comparing the top entries with linked contracts, and then looking the tender up on the portal. The source JSON has the same figure as the CSV. That shows only that the CSV copied it faithfully, not that the figure was right.

**A reviewer might check:** Why the open data includes deleted awards and leaves out their replacements.

**Outside checks & limits:** The tender is for a transaction advisor on a regional waste-facility feasibility study, which fits R9.6 million. The signed award letter has not been seen.

### Item 2: No linked contract matches its award value in the file

**In short:** The lost decimal point causes most of this. On portal amounts, 275 of the 353 awards with a non-zero contract equal their contract once the cents are removed, 5 are exactly R1 apart, and 73 still differ. Of those 73, 15 are awards deleted on the portal. The other 58 are the leads.

**What stood out:** None of the 413 contract-linked awards matches its contract value: 58 contracts are zero and 355 differ. Among the 355 non-zero mismatches, 279 (79%) have an award value equal to the contract value with extra digits appended (133 with one extra digit, 145 with two, and 1 with four). In 145 of the 279, the added digits are not all zeros (for example 85, 26 or 83), which looks like cents and would not come from simply multiplying by 10 or 100. Of the remaining 76, 25 have an award below the contract and 51 above it. Across these 76, 8 are within 0.1% of ×10, ×100 or ×115 (×100 plus 15% VAT), 12 more are within 10% of ×10 or ×100, 7 carry a placeholder award (0, 1, 10 or 100) and 2 a contract of R1, leaving 47 without an obvious explanation from the file alone.

**What the portal shows:** For the 353 awards found there, the awards total R3.92 billion against R3.80 billion in contracts (R2.95 billion without the deleted R964.6 million award in Item 1), and the median award equals its contract (1.0×, against 10× in the file). The contract values are in whole rands, so contracts lost their cents rather than their decimal point. Of the 73 that still differ, the portal amount is below the contract in 49 and above it in 24, and 6 of them have a placeholder amount on the portal.

**How it was detected:** Joining contracts to awards via `awardID` and comparing value strings digit by digit. The pattern recurs within individual buyers rather than reflecting a single buyer's convention (e.g., 16 of 35 linked awards at Cape Agulhas Municipality are roughly 100× their contract).

**Possible innocent explanations for the 58:** The contract may cover a different scope or term, include or exclude VAT, or be tracked in another system, and either figure may be a data-entry error.

**A reviewer might check:** Award letters and signed contracts for the 58 awards, starting with the largest differences.

**Limits:** Only 413 of 2,043 awards (20.2%) have a linked contract, so the other 1,630 cannot be compared with a contract. The portal comparison covers 1,612 of those and shows the same decimal fault.

### Item 3: Very large pharmaceutical awards with repeated rows (HP08-2026SSP)

**What stood out:** National Department of Health tender `HP08-2026SSP` (supply and delivery of semi-solid dosage forms and powders from 1 September 2026 to 31 August 2029) has five award rows across three suppliers. Two suppliers each appear twice with identical amounts (R13,011,817 and R13,152,421,169), while a third appears once at R553,236,976, spanning R13 million to R13.2 billion on a single tender.

**How it was detected:** Duplicate entries surfaced in the top 20 awards by value and were confirmed via a duplicate check on tender, supplier title, and value (4 duplicate rows in the entire file, 2 on this tender).

**Outside check (Health circular):** Multiplying item quantities by delivered unit prices in the Department of Health's [`HP08-2026SSP` contract circular (3 August 2026)](https://www.health.gov.za/wp-content/uploads/2026/08/HP08-2026SSP_Contract-Circular-3-Aug-2026.pdf) gives R5,532,369.76 (recorded as R553,236,976), R1,301,181.70 (recorded as R13,011,817), and R131,524,211.69 (recorded as R13,152,421,169). The portal shows the same three totals as the circular. Each file figure matches the circular total with the decimal point removed (dropping a trailing zero after the decimal on the middle figure), and each repeated row equals a supplier's full total rather than a separate line item. The circular lists over 20 suppliers, whereas the file shows three.

**What the portal shows:** The buyer entered the list of awards twice on 5 August 2026, at 10:43 and 10:52, and the first set is marked as deleted. The file has three awards from the deleted set (`74215`, `74217` and `74229`) and two from the live one (`74244` and `74256`), which is why two amounts appear twice. The portal has 25 live awards for this tender.

**Possible innocent explanations:** Multi-year national supply panels can be large, but matching decimal-stripped circular totals shows this is a data fault rather than a true R13 billion award.

**A reviewer might check:** Item-level calculations against the circular, and why the file has only five of the portal's awards for this tender.

**Limits:** Totals were calculated manually from item lines for one tender and three suppliers only, and most suppliers on the circular are absent from the file.

### Item 4: Awards recorded on cancelled tenders

**What stood out:** Eighteen of the 1,128 cancelled tenders (1.6%) carry an award record (one award each), and 3 of the 4,100 `complete` tenders also carry an award.

**How it was detected:** Cross-tabulating `tender_status` from main against award presence via `main_id`.

**Possible innocent explanations:** A tender may be awarded and later cancelled (such as when an award is set aside), or status updates may lag award records, compounded by the dataset's non-standard `status` usage.

**A reviewer might check:** Cancellation notices, dates, stated reasons, and whether each of the 18 awards was withdrawn.

**Limits:** The file includes no cancellation date or reason, and award status reads as `active` across awards, so termination cannot be confirmed from the data alone.

### Item 5: Award data is published very unevenly across buyers

**What stood out:** Among the 25 buyers with the most tenders, the share of tenders with an award record spans 0% to 81% (versus 27.5% overall), and three buyers with 49 to 74 tenders each have zero recorded awards.

| Buyer | Tenders | With an award | Share |
|---|---:|---:|---:|
| Rand Water | 74 | 0 | 0.0% |
| City of Tshwane | 51 | 0 | 0.0% |
| Vaal Central Water | 49 | 0 | 0.0% |
| Johannesburg Water | 195 | 8 | 4.1% |
| Ethekwini Metropolitan Municipality | 128 | 7 | 5.5% |
| Eskom | 473 | 53 | 11.2% |
| Cape Winelands District Municipality | 117 | 86 | 73.5% |
| Mossel Bay Municipality | 68 | 52 | 76.5% |
| South African Revenue Service | 53 | 43 | 81.1% |

**How it was detected:** Comparing tender counts per buyer against tenders with at least one award for the 25 buyers with the most tenders (46 or more each).

**Possible innocent explanations:** Buyers may record outcomes in separate systems or publish late, and because municipalities and SOEs are not required to report to National Treasury, gaps can reflect reporting choices rather than purchasing activity.

**A reviewer might check:** Whether low-coverage buyers submit award data to National Treasury and how their internal award registers compare against the file.

**Limits & parliamentary context:** Missing award records do not prove a tender went unawarded, so cross-buyer comparisons, including supplier concentration in Item 6, reflect reporting coverage alongside buying. A [written ministerial reply via the Parliamentary Monitoring Group](https://pmg.org.za/committee-question/33150/) confirms eTenders is not a comprehensive public procurement record, aligning with uneven coverage without explaining any single buyer's gap.

### Item 6: One supplier on several of a buyer's recorded awards (Western Cape - Health)

**What stood out:** One supplier accounts for 5 of Western Cape - Health's 30 recorded awards (16.7%), or 6 of 30 (20.0%) if a joint-venture award naming the same company is included. All 30 awards sit on separate tenders rather than multi-lot splits, out of 43 tenders on file for the buyer (30 awarded, or 69.8%).

**How it was detected:** Among the 17 buyers with 25 or more awards (excluding duplicates and cancelled tenders), Western Cape - Health has the highest top-supplier share and a Herfindahl-Hirschman Index (HHI) roughly 2.1× its theoretical floor for 30 awards; no other buyer exceeds an 8.0% top-supplier share. Concentration uses award counts rather than rand amounts due to value unreliability.

**Possible innocent explanations:** Repeat purchases of similar goods or services from a narrow supplier pool, a specialised category, or partial award reporting for the buyer.

**A reviewer might check:** Whether the five tenders fall in the same category, whether each used open competition, and the supplier's share across the buyer's full award records.

**Limits:** The file is missing awards on some of these tenders: the portal has 71 live awards on the same 30 tenders, so the supplier's true share may be quite different. At 30 awards, one or two records shift percentages noticeably; across the other 16 buyers, top-supplier shares range from 2.2% to 8.0% and HHI sits at most 1.6× the floor.

## Checks against outside sources

Besides the [portal comparison](#comparison-with-the-etenders-portal), high-value or unusual records were cross-checked against news and buyers' published materials, yielding results on the Health circular and nine spot-checked awards.

- **Gauteng, R96.5 billion award (Item 1):** Deleted on the portal and replaced by R9,646,442.00, which equals the contract.
- **Health, HP08-2026SSP (Item 3):** Confirmed for three suppliers against the buyer's contract circular as decimal-stripped totals; the portal comparison shows the same fault across the dataset.
- **City of Cape Town, 168S/2024/25:** The file has two awards: R53 billion (R530,000,000.00 on the portal, repeated on all 12 live awards) and one that is deleted on the portal. Not confirmed by the buyer: not found in the City's monthly Tenders Awarded lists for March–November 2025 (parsed via an extraction tool, so truncation is possible), and may appear under another month or format.
- **Magalies Water, RFB/MW/314/2025-26:** R536,627,690.86 on the portal (R53.7 billion in the file). Neither confirmed nor contradicted by the buyer: the notice of intent to award (9 March 2026) states no value.
- **News:** Targeted searches for these tenders and amounts found no reporting (a general TimesLive oversight piece did not cover these records).

**Spot checks of nine more awards:** Comparing file award values against buyer disclosures or aggregators citing the eTenders ID showed every checked award equalled the published figure with its decimal point removed (sometimes dropping trailing zeros after the decimal, producing ×10 instead of ×100); where a contract was linked, it matched the published amount in whole rands, pointing to the award field as the faulty one. All nine agree with the portal amounts, to the nearest rand where the published figure has no cents.

| Buyer and tender | File award (linked contract) | Published value | Source |
|---|---:|---:|---|
| City of Cape Town, 164G/2024/25 | 46,000,000,000 | 460,000,000.00 | [City Tenders Awarded list, Nov 2025](https://www.capetown.gov.za/_documents/resource.capetown.gov.za/documentcentre/Documents/Financial%20documents/Tenders-Awarded-Nov-2025.pdf) (awarded to three vendors; the file names one) |
| Western Cape - Health, WCGHCC0002/2025 | 3,168,313,256 | 31,683,133 | tenders-sa.org |
| Western Cape - Health, WCGHSC0447/2025 | 1,052,371,362 | 10,523,714 | tenders-sa.org |
| Justice, RFB 02 2025 | 115,266,570 (1,152,665) | 1,152,665.70 | Justice awarded tenders |
| Justice, RFQ 07/11/2025 | 310,748,400 (31,074,840) | 31,074,840.00 | Justice awarded tenders |
| Justice, RFQ 10 2025 | 11,626,500 (1,162,650) | 1,162,650.00 incl VAT | Justice awarded tenders |
| Justice, RFQ 11 2025 | 9,809,500 (980,950) | 980,950.00 incl VAT | Justice awarded tenders |
| Cape Agulhas, Q24-2024-25 | 561,432 (56,143) | 56,143 | tenders-sa.org |
| Eskom, OLT2126210 | 5,000,000 (500,000) | 500,000 (approval figure, not the award value) | Bidsstack |

**Limits of the spot checks:** Four of the nine are at Justice and selection was opportunistic (based on what was published online), not random. The tenders-sa.org and Bidsstack pages cite eTenders IDs rather than acting as independent sources, and the Eskom figure is an approval amount. SARS and SALGA had no other published values to check against, although their awards are covered by the portal comparison.
