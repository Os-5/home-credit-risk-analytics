# Vanguard Risk — Portfolio Default Risk & Underwriting Diagnostics

An end-to-end credit risk analytics and underwriting diagnostics system built on the **Home Credit Default Risk** dataset (`307,511` loan applications; `24,825` payment-difficulty cases; `8.1%` baseline difficulty rate). The project combines a 10-stage SQL Server star-schema warehouse pipeline, statistical reliability guardrails (95% Wilson confidence intervals, minimum sample-size filtering, and **Excess Cases** prioritization), and a multi-page Power BI report designed for risk and underwriting teams.

---

## Executive Summary & Problem Statement

Standard portfolio reporting often misleads underwriting teams in two ways:
1. **High rates in tiny cohorts** create false alarms due to small-sample noise.
2. **Raw case counts** favor massive, low-risk segments while overlooking mid-sized or high-volume cohorts that generate disproportionate defaults above the portfolio baseline.

**Vanguard Risk** addresses this by pairing a **grain-safe SQL warehouse** with **actionable risk prioritization**:
* Aggregates multi-source credit history (`bureau`, `previous_application`, `installments_payments`) to a strict **one-row-per-application** grain before joining, preventing row multiplication (fan-out) and preserving referential integrity.
* Quantifies concentrated portfolio impact using **Excess Cases** (`Actual Difficulty Cases - [Applications × Portfolio Difficulty Rate]`) alongside **Risk Index** and **95% Wilson confidence intervals**.
* Enforces **responsible analytics boundaries**: demographic attributes such as age and family status are presented strictly as descriptive context, never as automated underwriting rules, and gender is excluded from decisioning.

---

## Data Source & Repository Scope

* **Raw Dataset (Not Committed — 2.68 GB):** Sourced from the [Home Credit Default Risk competition on Kaggle](https://www.kaggle.com/competitions/home-credit-default-risk/data) (`application_train`, `bureau`, `previous_application`, `installments_payments`, etc.). Because the full raw dataset is ~2.68 GB, raw source files are excluded from Git.
* **Included in Repository:** SQL scripts (`01` through `10`), DAX measure definitions (`measures.dax`), supporting project/report artifacts (`data/`, `reports/`), and documentation.

---

## Architecture & 10-Step SQL Warehouse Pipeline

The warehouse is implemented in **Microsoft SQL Server (`HomeCreditDB`)** across `stg`, `analytics`, and `warehouse` schemas:

| Step | Script | Purpose & Engineering Rationale |
| :--- | :--- | :--- |
| **01** | `01_create_database_and_staging.sql` | Creates `HomeCreditDB` and `stg` / `analytics` schemas; defines `stg.application_train` (`SK_ID_CURR` PK) at 1 row per application. |
| **02** | `02_clean_view_and_validation.sql` | Builds `analytics.vw_application_clean` (age/bands, `365243` `DAYS_EMPLOYED` sentinel isolation, `'Not reported'` / `'XNA'` normalization, income capping/outlier flags, financial ratios) plus validation checks. |
| **03** | `03_create_history_staging.sql` | Creates `stg.bureau` (`SK_ID_BUREAU` PK) and `stg.previous_application` (`SK_ID_PREV` PK) with `SK_ID_CURR` indexes for customer-level rollups. |
| **04** | `04_history_aggregates_and_checks.sql` | Aggregates bureau and prior application histories per customer (`vw_bureau_by_customer`, `vw_previous_by_customer`), left-joins into `vw_application_enriched` without row fan-out, and runs checks `A–F`. |
| **05** | `05_create_installments_staging.sql` | Sets `SIMPLE` recovery and creates `stg.installments_payments` as a heap table to support high-volume (~13.6M row) partial-payment ingestion. |
| **06** | `06_installments_aggregates_and_checks.sql` | Collapses partial payments to installment grain (`analytics.installment_level`), rolls up per customer (`vw_installments_by_customer`), joins into `vw_application_full`, and runs checks `A–H`. |
| **07** | `07_view_fixes.sql` | Applies targeted view refinements (`CREATE OR ALTER VIEW` + `sp_refreshview`) for `'Not applicable'` organization types, non-negative bureau debt / capped debt-to-credit ratio, and no-payment installment routing. |
| **08** | `08_warehouse_ddl.sql` | Defines the `warehouse` Kimball star schema (`Fact_LoanApplications`, 6 dimension tables with sort columns and `UNIQUE` constraints, `Map_OrganizationSector`, FK indexes, and ETL/reconciliation log tables). |
| **09** | `09_warehouse_prepared_view.sql` | Creates `warehouse.vw_Source_Prepared` so dimension loads and fact loads share identical labels, bands, sort keys, and capped income logic. |
| **10** | `10_warehouse_load_procedure.sql` | Implements `warehouse.usp_Load_Warehouse` (`SET XACT_ABORT ON`, `TRY...CATCH`, `#src` temp snapshot, `-1` `'Unassigned'` dimension members, `LEFT JOIN` + `ISNULL(..., -1)` FKs, 12 reconciliation checks, and atomic commit/rollback logging). |

---

## Semantic Layer & Statistical Guardrails (`measures.dax`)

All visuals bind to centralized DAX measures in `_Measures` rather than raw columns:

* **Portfolio Baseline (`REMOVEFILTERS`):** Locks `Portfolio Applications`, `Portfolio Difficulty Cases`, and `Portfolio Difficulty Rate` (`8.1%`) across slicers so segment comparisons stay anchored to the portfolio benchmark.
* **Risk & Impact Metrics:**
  * `Risk Index` = `Difficulty Rate / Portfolio Difficulty Rate` (`1.00x` = portfolio average).
  * `Rate Gap vs Portfolio (pp)` = percentage-point spread against baseline.
  * `Expected Cases` = `Applications × Portfolio Difficulty Rate`.
  * `Excess Cases` = `Difficulty Cases - Expected Cases` (ranks segments by extra defaults above baseline).
* **Sample Reliability & Uncertainty:**
  * `Min Sample Size` slider (`0–2000` in steps of `50`, default `100`) gates `Is Reliable` and blanks unreliable rates via `Difficulty Rate (Reliable)`.
  * `Rate CI Low` and `Rate CI High` compute **95% Wilson confidence intervals** (`Z = 1.96`).
  * `Is High Risk Segment` flags cohorts that meet the minimum sample threshold, have `Rate CI Low > Portfolio Difficulty Rate`, and reach at least `1.2x` the portfolio rate.
* **Ratio-of-Sums History Measures:** Computes `Installment Late Share`, `Previous Refusal Share`, and `Bureau Debt to Credit` from summed numerators and denominators rather than averaging pre-computed ratios.

---

## Power BI Dashboard Structure

* **Overview:** Headline KPIs (`308K` applications, `25K` difficulty cases, `8.1%` difficulty rate, `513.5K` median loan, `147.2K` median income), key finding callouts, **Where the cases are** (`Excess Cases` ranking), global slicers (*Contract Type*, *Income Source*, *Min sample size*), and a reading guide.
* **Applicants:** Demographic and profile breakdowns (including descriptive context vs. underwriting signals).
* **Repayment:** Historical installment lateness, prior application refusals, and credit bureau coverage/overdue diagnostics.
* **Priorities:** Ranked high-risk segments filtered by statistical reliability and excess default volume.
* **Governance:** Metric definitions, methodological guardrails, data limitations, and responsible usage notes.

---

## Setup & Reproduction Guide

1. **Download Raw Data:** Download the competition files from [Kaggle — Home Credit Default Risk](https://www.kaggle.com/competitions/home-credit-default-risk/data) and place/stage them into your SQL Server ingestion workflow.
2. **Build & Populate the SQL Warehouse:** Execute scripts `01_create_database_and_staging.sql` through `10_warehouse_load_procedure.sql` in order in SQL Server Management Studio (SSMS) / `sqlcmd`, load staging tables (`stg.application_train`, `stg.bureau`, `stg.previous_application`, `stg.installments_payments`), and run `EXEC warehouse.usp_Load_Warehouse;`.
3. **Configure Power BI:**
   * Connect Power BI Desktop to the `warehouse` tables (`Fact_LoanApplications` and the six `Dim_*` tables) with single-direction (`1:*`) relationships from dimensions to the fact table.
   * Create the `_Measures` table and `Min Sample Size = GENERATESERIES ( 0, 2000, 50 )` parameter table.
   * Run `measures.dax` in DAX Query View, verify the `EVALUATE` acceptance tests against the `EXPECT` comments, and apply the measures to the model.
```[cite: 1, 2, 3]
