# Retail Pharmacy Data Intelligence

## 1. Project Overview

This project transforms pharmacy retail data into governed business insights through data profiling, data quality validation, analytical SQL views, business performance analysis, interactive reporting and a Databricks Genie Agent.

The project is based on a synthetic South African pharmacy group operating across 40 stores. It uses Databricks to consolidate sales, product, customer, store, membership, campaign and legacy reporting data into a consistent reporting layer.

**Platform:** Databricks  
**Schema:** `workspace.pharmacy_intelligence`  
**Reporting period:** January 2025 – 1 July 2026  
**Currency:** South African rand (R)

### Dataset at a glance

| Measure | Volume |
|---|---:|
| Source tables | 10 |
| Sales lines | 315,182 |
| Stores | 40 |
| Products | 798 |
| Distinct customers | 6,240 |

### Project resources

- **Interactive dashboard:** https://dbc-d75e78b3-1969.cloud.databricks.com/dashboardsv3/01f1faee76e71ac99921a6bb634d491f/published?o=7474646627853860
- **Databricks Genie Agent:** https://dbc-d75e78b3-1969.cloud.databricks.com/genie/rooms/01f1fae762b719f3a88bee208b728734?o=7474646627853860
- **SQL views:** `views.sql`
- **Technical and business submission:** `SUBMISSION.md`
- **Data Agent testing report:** `Data agent report.pdf`

---

## 2. Key Business Findings

### 2.1 Sales performance

FY2027 year-to-date net sales were **R57,770,459**, representing growth of **17.9%** compared with the equivalent fiscal days in FY2026.

The latest six complete months recorded growth of **14.3%** compared with the corresponding prior-year period.

### 2.2 Sales growth drivers

The overall sales increase was approximately **R9.8 million**.

The growth decomposition indicated the following contributions:

- Volume: 52%
- Price: 47%
- Product mix: 6%
- Discounts: -8%
- Dispensing fees: +3%

Percentages may not total exactly 100% because of rounding.

### 2.3 Category and store performance

| Category | Year-on-year growth |
|---|---:|
| Wellness Food | 26.7% |
| Beauty | 25.5% |
| Baby | 20.1% |
| Pharmacy OTC | 11.1% |
| Dispensary | 8.1% |
| Front Shop | 3.3% |

Beauty recorded the largest rand increase at approximately R4.6 million.

Thirty-nine of the 40 stores recorded positive growth. Gauteng Crossing 009 recorded the highest growth at 38%, while KwaZulu-Natal Plaza 032 declined by 4.6%.

### 2.4 Wellness Club customer value

Annual spend per purchasing member by membership tier:

| Membership tier | Annual spend per member |
|---|---:|
| Platinum | R106,448 |
| Gold | R43,437 |
| Silver | R16,652 |
| Blue | R7,155 |

The analysis identified **6,237 purchasing members**.

### 2.5 March 2026 campaign performance

The campaign analysis compared treatment and holdout members over a 12-week period.

Treatment members recorded approximately **R1,565 additional spend per member** compared with the holdout group. The estimated 95% confidence interval was R864–R2,266.

The results indicate a positive spending difference. However, campaign expansion should only be recommended if the additional margin generated is sufficient to cover campaign costs.

### 2.6 Category profitability

The estimated margin analysis indicated:

- Baby: 59.3%
- Dispensary: 5.5%

These estimates are indicative because product cost information was available for only part of the product range. Cost coverage represented approximately 67–76% of sales value, depending on the reporting period.

### 2.7 Marketing and legacy reporting findings

The Marketing summary reported sales figures approximately 7.8–8.8% below the governed net sales figures across categories. The June 2026 difference was approximately 35–38%.

The review also identified inconsistent definitions between reports with similar names. One legacy membership report overstated member counts by approximately 36%.

---

## 3. Submission Contents

| File / Deliverable | Description |
|---|---|
| `README.md` | Project overview, key findings, architecture and execution instructions |
| `views.sql` | SQL scripts for creating governed analytical views |
| `SUBMISSION.md` | Detailed business analysis, metric definitions, assumptions and recommendations |
| `Key Findings Report` | Consolidated summary of the key business findings, performance insights and recommendations |
| `Head_of_Retail.lvdash.json` | Interactive retail dashboard |
| `Pharmacy_Data_Intelligence_agent.ipynb` | Python-based data profiling, analysis and Genie Agent setup |
| `Data agent report.pdf` | Genie Agent architecture, benchmark testing results and limitations |

---

## 4. How to Run the Project

### Step 1: Check the source tables

Confirm that the 10 source tables are available in:

`workspace.pharmacy_intelligence`

If the source schema differs, update the schema references in the SQL scripts.

### Step 2: Create the analytical views

1. Open Databricks SQL Editor.
2. Select the appropriate SQL warehouse.
3. Open `views.sql`.
4. Execute the statements from top to bottom.
5. Confirm that the analytical views have been created successfully.

### Step 3: Import the dashboard

1. Open Databricks Dashboards.
2. Select the import dashboard option.
3. Import `Head_of_Retail.lvdash.json`.
4. Confirm the data sources and refresh the dashboard.

The published dashboard can also be accessed using the project dashboard link in Section 1.

### Step 4: Run the analysis notebook

1. Open `Pharmacy_Data_Intelligence_agent.ipynb`.
2. Attach it to the appropriate Databricks compute resource.
3. Run the notebook cells in sequence.
4. Review the findings printed in Section 7.4.

Output table creation is disabled by default. Set `WRITE_OUTPUTS=True` only when you intend to write the output tables.

### Step 5: Access the Genie Agent

The published Genie Agent can be accessed using the link in Section 1.

The agent uses seven governed objects, a defined instruction set and example SQL queries to support business questions.

---

## 5. Solution Architecture

The solution follows a layered reporting approach:

**Source tables → Governed analytical views → Dashboard and Genie Agent**

- **Source layer:** Original pharmacy datasets.
- **Analytical layer:** Governed `agent_*` views containing reusable business logic.
- **Dashboard layer:** `dash_*` views designed for reporting and visual analysis.
- **Business intelligence layer:** Interactive dashboard and Databricks Genie Agent.

The `agent_sales` view provides a centralised sales definition used across the analysis.

---

## 6. Business Definitions and Metric Logic

| Metric | Definition |
|---|---|
| Net sales | Gross sales less discounts, plus dispensing fees. Reconciles to `net_amount`. Returns are netted off. |
| Fiscal period | Uses the fiscal calendar in `dim_date`, rather than calendar months. |
| FY2027 YTD | Compares the same number of fiscal days in FY2027 and FY2026. |
| Sales growth | Latest six complete months compared with the equivalent prior-year months. |
| Member tier | Membership tier valid on the transaction date. |
| Estimated margin | (Gross sales − discounts − quantity × cost) ÷ (Gross sales − discounts), for costed lines. |
| Campaign uplift | Difference in 12-week spend between treatment and holdout members, with a 95% confidence interval. |

---

## 7. Data Quality and Validation

The profiling and validation process covered all 10 source tables.

Key findings included:

- Sales line keys were unique.
- Populated foreign keys resolved to their corresponding dimension records.
- `net_amount` reconciled across all 315,182 sales lines.
- All 40 stores were represented across the 19 reporting months.
- Membership history contained 8,474 records covering 6,240 customers.
- Returns represented 6,422 sales lines (2.04%) and were retained and netted off in sales reporting.
- Product cost information was available for 575 of 798 products.
- Twenty cost records had missing dates.
- Cost information began on 30 November 2025.
- July 2026 contained data only up to 1 July and was excluded from complete-month trend analysis.

The legacy `as_of` field also contained inconsistent reporting periods, including months, dates, 12-week windows and fiscal years.

---

## 8. Databricks Genie Agent

### 8.1 Purpose and scope

The Databricks Genie Agent allows business users to ask plain-English questions about pharmacy group data and receive answers supported by SQL queries against governed analytical views.

Its purpose is to ensure that business definitions and calculation logic are maintained in the data layer rather than recreated in individual questions.

The agent covers seven responsibilities:

1. Understanding business data, including sales, products, customers, stores, campaigns and fiscal calendars.
2. Revenue by category and fiscal period.
3. Wellness Club membership and annual spend per member.
4. Sales growth by category and store, including price and volume effects.
5. Profitability and Marketing reconciliation.
6. March 2026 campaign performance and holdout sample sizing.
7. Legacy report review, including redundancy, conflicting definitions and discrepancies.

### 8.2 Agent architecture

The agent is built in Databricks Genie over seven governed objects in `workspace.pharmacy_intelligence`.

| Governed object | Description |
|---|---|
| `agent_sales` | One row per sales line with fiscal calendar, product, store, tier at purchase and estimated cost |
| `agent_members` | Current record per Wellness Club member |
| `agent_campaign_members` | Campaign audience with spend 12 weeks before and after the send date |
| `agent_marketing_recon` | Marketing monthly category sales alongside gold-layer values |
| `agent_legacy_reports` | Legacy reports with usage and a low-use flag |
| `agent_holdout_sample_size` | Holdout sample needed for a 5% uplift |
| `legacy_report_figures` | Figures published by legacy reports |

Three components guide the agent:

- A short instruction set covering net sales, fiscal periods, member definitions and estimated margins.
- Eleven example questions with corresponding SQL.
- Benchmark questions phrased differently from the examples.

Before use, SQL answers were compared with the Pandas analysis in the notebook.

### 8.3 Benchmark testing results

**Test date:** 19 December 2026

<badge color="success">11 of 11 functional questions passed</badge>

The agent passed all 11 functional benchmark questions. It also correctly declined the additional question it was expected to decline.

A pass means that the SQL generated by the agent returned the same numerical results as the reference query.

| Benchmark area | Result |
|---|---|
| Revenue by category and fiscal month | Passed |
| FY2027 performance compared with FY2026 | Passed |
| Annual spend by Wellness Club tier | Passed |
| Store ranking by recent growth | Passed |
| Price and volume growth analysis | Passed |
| Category profitability | Passed |
| Marketing reconciliation | Passed |
| March campaign evaluation | Passed |
| Holdout sample size for 5% uplift | Passed |
| Legacy report retirement recommendations | Passed |
| R01 March 2026 published figure | Passed |

**Expected refusal test:** The question, "What is our VAT liability?", was correctly declined because the available data did not support a VAT liability calculation.

### 8.4 Testing observations

The benchmark exercise also confirmed important interpretation details:

- Annual member expenditure is calculated per customer, grouped by Wellness Club tier, over the preceding 12 full months.
- Recent store growth compares the latest six complete months against the same period a year earlier.
- The R01 March 2026 figure measures gross sales before discounts (till amount), while the standard net sales measure deducts discounts.

These observations help demonstrate that the agent can interpret differently worded questions while applying the agreed business definitions.

### 8.5 Agent limitations

The agent answers questions using the available data and defined business logic. It does not make business decisions.

Known limitations include:

- Margin is an estimate because costs cover only part of the product range and begin in November 2025.
- VAT, historical costs, supplier reimbursements and campaign costs are unavailable.
- Marketing and legacy report definitions are not fully documented, limiting the explanation of reconciliation differences.
- The campaign comparison assumes holdout members were selected randomly; this has not been independently confirmed.

The full benchmark results and testing observations are documented in `Data agent report.pdf`.

---

## 9. Legacy Reporting Review

The review covered 12 legacy reports and identified opportunities to reduce duplication and improve consistency.

Key findings:

- R09 had no recorded views and was recommended for retirement.
- R10 had four views but was covered by R05 and was recommended for retirement.
- R01 and R08 both used the name *Category Sales Monthly* but applied different sales definitions.
- R01's March 2026 figure of approximately R14.18 million matched gross sales without returns, despite the report description indicating that returns were included.
- R03 counted customer records rather than distinct customers.
- R07 reported an uplift of R189.40 compared with the R1,565 uplift calculated in the governed analysis. The calculation method requires confirmation from the report owner.

The review recommends clarifying report ownership, definitions and refresh requirements before retiring or replacing reports.

---

## 10. Campaign Holdout Sample Size

The campaign analysis assessed the sample size required to detect a 5% uplift.

Based on an estimated baseline spend of R8,397, a 5% uplift represents approximately R420.

The estimated sample requirements were:

| Scenario | Required sample per group |
|---|---:|
| Unadjusted calculation | 7,521 |
| Adjusted for prior spend | 5,267 |

The actual campaign groups contained:

- Treatment: 2,422 members
- Holdout: 1,054 members

The observed campaign difference was positive, but the available sample sizes should be considered when interpreting the findings.

---

## 11. Assumptions and Limitations

The analysis was completed using the available source data and the following assumptions:

1. Dispensing fees are included in net sales.
2. Returns are retained and netted off against sales.
3. The latest dated product cost within the 12-month cost window is used for the indicative margin calculation.
4. Products without usable cost information are excluded from margin calculations.
5. The holdout group is assumed to represent members who were intentionally not sent the campaign.
6. Random assignment to treatment and holdout groups has not been independently confirmed. Pre-campaign matching was used.
7. VAT, supplier reimbursements and campaign costs were not available in the supplied data.
8. SQL logic was tested against a local Spark copy using synthetic data before execution against the Databricks source tables.

These limitations should be considered when using the findings for commercial decisions.

---

## 12. Recommended Next Steps

1. Confirm and certify the definitions of recurring business metrics.
2. Resolve the discrepancies between Marketing and governed net sales.
3. Confirm the calculation methodology used in the legacy campaign report.
4. Review missing product cost information to improve margin coverage.
5. Retire redundant legacy reports after stakeholder approval.
6. Refresh the dashboard on an agreed reporting schedule.
7. Monitor Genie Agent performance as business questions and data definitions evolve.
8. Confirm campaign economics before recommending further investment.

For the detailed analysis, metric certification recommendations, assumptions and stakeholder questions, refer to `SUBMISSION.md`.
