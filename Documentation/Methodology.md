
# ⚙️ Data Preparation & Analysis Methodology

### Business Performance Diagnosis & Profitability Analytics

![Methodology](https://img.shields.io/badge/Approach-Structured%20Analytics-2563EB?style=for-the-badge)
![Excel](https://img.shields.io/badge/Tool-Microsoft%20Excel-217346?style=for-the-badge&logo=microsoftexcel&logoColor=white)
![Data](https://img.shields.io/badge/Sales%20Rows-75%2C000-16A34A?style=for-the-badge)

**How the source tables are organized, analyzed, validated, and
presented in the Excel dashboard.**
:::

------------------------------------------------------------------------

## 🎯 1. Purpose of This Document

This document explains the methodology used to develop the **Business
Performance Diagnosis & Profitability Analytics** Excel workbook.

It describes the source data, workbook organization, preparation
approach, analytical stages, KPI interpretation, validation
considerations, and the way analysis is presented through dashboard
pages.

The methodology is based on the supplied workbook structure. It does not
assume that unrecorded cleaning, automation, or transformation steps
were performed.

------------------------------------------------------------------------

## 🧭 2. End-to-End Analytical Approach

The project follows a structured sequence:

  ------------------------------------------------------------------------
                         Stage Activity              Output
  ---------------------------- --------------------- ---------------------
                            01 Understand the        Business questions
                               business objectives   and analysis scope

                            02 Inspect source tables Understanding of
                                                     fields, records, and
                                                     table purpose

                            03 Organize workbook     Source tables
                               data                  available on separate
                                                     worksheets

                            04 Prepare analysis      Supporting analysis
                               views                 and helper worksheets

                            05 Define and review     Consistent
                               KPIs                  performance measures

                            06 Analyze business      Revenue,
                               performance           profitability,
                                                     product, order, and
                                                     return analysis

                            07 Build dashboard pages Four dashboard views

                            08 Review calculation    Validation checks and
                               logic                 interpretation notes

                            09 Communicate results   Dashboard and
                                                     supporting
                                                     documentation
  ------------------------------------------------------------------------

------------------------------------------------------------------------

## 🗂️ 3. Source Data Understanding

The project uses nine source tables representing sales transactions,
returns, targets, and descriptive business dimensions.

  ------------------------------------------------------------------------
  Source Table                                  Rows Main Use
  --------------------- ---------------------------- ---------------------
  `fact_sales`                                75,000 Sales, order,
                                                     revenue, cost, and
                                                     profit analysis

  `fact_returns`                               3,163 Return and refund
                                                     analysis

  `fact_targets`                                 540 Monthly regional
                                                     target comparisons

  `dim_date`                                   1,369 Calendar-based
                                                     analysis

  `dim_customers`                              4,000 Customer and segment
                                                     analysis

  `dim_products`                                 400 Product and category
                                                     analysis

  `dim_regions`                                   12 Geographic analysis

  `dim_salespersons`                              96 Salesperson and team
                                                     analysis

  `data_dictionary`                                8 Source-table
                                                     descriptions
  ------------------------------------------------------------------------

The row counts above refer to data records, excluding header rows.

### 3.1 Fact and Dimension Structure

**Fact tables** contain business events and measurable values:

-   `fact_sales` -- sales transaction records and financial measures.
-   `fact_returns` -- return records and refund amounts.
-   `fact_targets` -- revenue and profit targets by month and region.

**Dimension tables** provide descriptive context:

-   `dim_date` -- calendar attributes.
-   `dim_customers` -- customer attributes.
-   `dim_products` -- product hierarchy and pricing/cost attributes.
-   `dim_regions` -- geographic attributes.
-   `dim_salespersons` -- sales representative attributes.

The `data_dictionary` table provides descriptions of the supplied source
tables.

------------------------------------------------------------------------

## 🧹 4. Data Preparation Methodology

### 4.1 Source Table Organization

The source data is retained in the Excel workbook as separate
worksheets. This makes each table independently accessible for review
and analysis.

The workbook includes the original source-table worksheets:

-   `fact_sales`
-   `fact_returns`
-   `fact_targets`
-   `dim_date`
-   `dim_customers`
-   `dim_products`
-   `dim_regions`
-   `dim_salespersons`

It also includes the `data_dictionary` reference worksheet.

### 4.2 Supporting Analysis Worksheets

In addition to the source tables, the supplied dashboard workbook
contains supporting worksheets used to organize analysis and dashboard
outputs.

  Worksheet                         Role in the Workbook
  --------------------------------- -------------------------------------------
  `Pivot Analysis`                  Consolidated KPI and trend analysis
  `Revenue Pivots`                  Revenue and order-status analysis
  `Profitability Pivots`            Profitability and cost-component analysis
  `Sales and Return Pivot`          Sales and return measures
  `Actual Revenue Summary`          Actual revenue and target summary
  `Heat Map`                        Supporting comparison view
  `Sales by Category`               Category-level sales summary
  `Return Rate by Category (2)`     Category-level return-rate summary
  `Returns Trend`                   Return trend summary
  `Sales by Product by Year`        Product-level sales summary
  `Top 5 Products by Return Rate`   Product return-rate analysis
  `Sales by Product`                Product-level sales summary
  `Returns by Product`              Product-level return summary

The workbook also contains `Sales` and `Returns` analysis worksheets
with additional fields used in the reporting model.

### 4.3 Data Preparation Principles

The following principles should be applied when reviewing or extending
the workbook:

1.  Preserve the original source records.
2.  Keep transaction tables distinct from descriptive dimension tables.
3.  Confirm data types for dates, identifiers, percentages, quantities,
    and monetary values.
4.  Check that key fields are populated where required.
5.  Check duplicate identifiers and the expected grain of each table.
6.  Validate relationships before combining tables.
7.  Document any calculated columns, filters, or exclusions.
8.  Keep source values distinguishable from calculated or summarized
    values.

> **Transparency note:** The workbook contains supporting analysis
> sheets and additional reporting fields. This document does not claim
> that a particular automated ETL pipeline, Power Query workflow, or
> data-cleaning script was used unless it is explicitly present in the
> project files.

------------------------------------------------------------------------

## 🔗 5. Relationship and Granularity Review

The following fields are available as candidate keys for connecting
tables:

  -----------------------------------------------------------------------
  Analysis Area                       Candidate Relationship
  ----------------------------------- -----------------------------------
  Sales to customers                  `fact_sales.Customer_ID` →
                                      `dim_customers.Customer_ID`

  Sales to products                   `fact_sales.Product_ID` →
                                      `dim_products.Product_ID`

  Sales to regions                    `fact_sales.Region_ID` →
                                      `dim_regions.Region_ID`

  Sales to salespeople                `fact_sales.Salesperson_ID` →
                                      `dim_salespersons.Salesperson_ID`

  Sales to calendar                   `fact_sales.Order_Date` →
                                      `dim_date.Date`

  Returns to sales orders             `fact_returns.Order_ID` →
                                      `fact_sales.Order_ID`

  Returns to products                 `fact_returns.Product_ID` →
                                      `dim_products.Product_ID`

  Returns to customers                `fact_returns.Customer_ID` →
                                      `dim_customers.Customer_ID`

  Targets to regions                  `fact_targets.Region_ID` →
                                      `dim_regions.Region_ID`

  Targets to calendar                 `fact_targets.Month_Start` →
                                      `dim_date.Date`
  -----------------------------------------------------------------------

### Granularity checks

Before joining or comparing data, confirm:

-   Whether `Order_ID` is unique in the sales table or whether the table
    is at order-line grain.
-   Whether each dimension key is unique.
-   Whether return records can contain multiple records for the same
    order or product.
-   Whether target records are unique at the month-and-region level.
-   Whether dates in the fact tables are covered by the date dimension.

These checks help prevent duplicated rows and inflated sums after joins.

------------------------------------------------------------------------

## 📐 6. KPI Development & Calculation Logic

The workbook analyzes operational and financial indicators. KPI
definitions should be consistent across dashboard pages.

  -----------------------------------------------------------------------
  KPI                                 General Calculation /
                                      Interpretation
  ----------------------------------- -----------------------------------
  Total Orders                        Count of order records at the
                                      chosen order grain

  Completed Orders                    Count of records with completed
                                      order status

  Cancelled Orders                    Count of records with cancelled
                                      order status

  Gross Sales                         Sum of `Gross_Sales` for the
                                      selected population

  Net Revenue                         Sum of `Net_Revenue` for the
                                      selected population

  COGS                                Sum of `COGS` for the selected
                                      population

  Gross Profit                        Sum of `Gross_Profit` for the
                                      selected population

  Gross Margin                        Gross Profit ÷ Net Revenue

  Operating Profit                    Sum of `Operating_Profit` for the
                                      selected population

  Operating Profit Margin             Operating Profit ÷ Net Revenue

  Average Order Value                 Net Revenue ÷ eligible order count

  Average Discount Rate               Defined average of `Discount_Pct`;
                                      specify whether it is a simple or
                                      weighted average

  Total Returns                       Count of return records, using
                                      `Return_ID`

  Refund Amount                       Sum of `Refund_Amount`

  Return Rate                         Return count ÷ clearly defined
                                      eligible sales/order denominator

  Refund-to-Revenue Ratio             Refund Amount ÷ clearly defined
                                      revenue measure

  Average Refund per Return           Refund Amount ÷ return-record count

  Revenue Target Achievement          Actual Revenue ÷ Revenue Target

  Profit Target Achievement           Actual Profit ÷ Profit Target
  -----------------------------------------------------------------------

### 6.1 Important Interpretation Rules

-   **Order status:** Completed and cancelled orders must be treated
    separately. Cancelled order values should not automatically be
    treated as completed sales revenue.
-   **Revenue basis:** State whether a KPI includes all statuses or only
    completed orders.
-   **Gross versus net:** Gross Sales and Net Revenue are distinct
    measures.
-   **Profitability:** Gross Profit and Operating Profit are distinct
    measures.
-   **Returns:** Refunds are recorded in `fact_returns`. Do not deduct
    them again from a revenue measure without confirming the revenue
    definition.
-   **Rates:** Every rate requires a documented numerator and
    denominator.
-   **Targets:** Actual and target values must be aligned to the same
    time period and region.
-   **Discounts:** A simple average discount percentage is not the same
    as a sales-weighted discount rate.

For full KPI definitions and validation rules, see
`04_KPI_Definitions_and_Validation.md`.

------------------------------------------------------------------------

## 📊 7. Analytical Workstreams

### 7.1 Executive Performance Analysis

**Objective:** Present a consolidated view of the business.

Measures and topics include:

-   Order volume and order status
-   Gross Sales and Net Revenue
-   Gross Profit and Operating Profit
-   Operating Profit Margin
-   Customer and return indicators
-   Revenue growth indicators

**Output:** `Executive Overview`

### 7.2 Revenue & Growth Analysis

**Objective:** Examine revenue performance over time and against
targets.

Analysis includes:

-   Gross Sales and Net Revenue
-   Monthly and yearly revenue patterns
-   Revenue growth
-   Average Order Value
-   Actual revenue compared with revenue targets
-   Revenue by relevant business dimensions

**Output:** `Revenue & Growth`

### 7.3 Profitability & Product Analysis

**Objective:** Understand cost, profit, margin, discount, and product
performance.

Analysis includes:

-   COGS
-   Gross Profit and Gross Margin
-   Operating Profit and Operating Profit Margin
-   Shipping Cost
-   Discount measures
-   Product and category performance

**Output:** `Profitability & Product Analysi`

### 7.4 Sales Operations & Returns Analysis

**Objective:** Review order outcomes and post-sales return activity.

Analysis includes:

-   Completed and cancelled orders
-   Return record counts
-   Refund amount
-   Return reasons
-   Category-level return rates
-   Product-level return analysis

**Output:** `Sales Operations & Returns`

------------------------------------------------------------------------

## 🖥️ 8. Dashboard Development Method

The workbook organizes its reporting into four dashboard pages,
supported by analysis and pivot worksheets.

  -----------------------------------------------------------------------
  Dashboard Page                      Supporting Worksheets
  ----------------------------------- -----------------------------------
  Executive Overview                  `Pivot Analysis` and supporting KPI
                                      summaries

  Revenue & Growth                    `Revenue Pivots`,
                                      `Actual Revenue Summary`

  Profitability & Product Analysis    `Profitability Pivots`,
                                      product/category summaries

  Sales Operations & Returns          `Sales and Return Pivot`, return
                                      and product summaries
  -----------------------------------------------------------------------

### Dashboard design principles

-   Place high-priority KPIs where users can identify them quickly.
-   Group related metrics and visuals by business topic.
-   Use consistent labels and number formats.
-   Distinguish currency, percentages, counts, and dates.
-   Keep chart titles and axes descriptive.
-   Ensure that dashboard totals agree with their supporting analysis.
-   Make assumptions and filters clear to dashboard users.

------------------------------------------------------------------------

## 🧪 9. Data Validation & Quality Review

Validation should be performed at both the source-table level and the
KPI/reporting level.

### 9.1 Source-Level Checks

  -----------------------------------------------------------------------
  Check                               What to Review
  ----------------------------------- -----------------------------------
  Row counts                          Compare table record counts with
                                      the expected source counts

  Missing values                      Inspect missing identifiers, dates,
                                      statuses, and measures

  Duplicate keys                      Check identifiers expected to be
                                      unique

  Data types                          Confirm dates, numbers,
                                      percentages, and text fields

  Key integrity                       Confirm fact-table keys match the
                                      intended dimensions

  Date coverage                       Confirm relevant dates exist in the
                                      calendar table

  Numeric ranges                      Review unexpected negative, zero,
                                      or extreme values

  Categories                          Review inconsistent status,
                                      channel, category, and reason
                                      labels
  -----------------------------------------------------------------------

### 9.2 KPI-Level Checks

-   Reconcile dashboard KPI totals with supporting analysis.
-   Confirm order-status filters.
-   Compare revenue and profit totals at the same reporting grain.
-   Check for duplicate inflation after joins.
-   Validate target aggregation by month and region.
-   Confirm return-rate and refund-ratio denominators.
-   Check that percentage formatting does not change the underlying
    calculation.

### 9.3 Reconciliation Principle

A dashboard value should be traceable to its source records and
calculation logic. If two reports show different values, first compare
their filters, aggregation levels, date ranges, and definitions before
assuming one is incorrect.

------------------------------------------------------------------------

## 📌 10. Limitations & Assumptions

1.  The analysis reflects the supplied dataset and workbook, not live
    company systems.
2.  Business definitions not explicitly supplied with the data must be
    confirmed before being treated as official definitions.
3.  The appropriate denominator for return rate depends on the intended
    business definition.
4.  Revenue and profit figures depend on the selected order-status
    filters.
5.  Target comparisons are meaningful only when actuals and targets use
    matching periods and geographic levels.
6.  A relationship inferred from matching field names must still be
    validated against actual key values.
7.  Dashboard findings should be described as observations from the
    dataset, not as proven causes of business outcomes.

------------------------------------------------------------------------

## 🔄 11. Reproducibility & Refresh Guidance

When using a refreshed dataset:

1.  Keep the source table names and expected column structures
    consistent.
2.  Replace or append source records according to the intended refresh
    process.
3.  Recheck row counts and key uniqueness.
4.  Revalidate table relationships.
5.  Refresh the supporting analysis and pivot outputs using the
    workbook's configured Excel refresh process.
6.  Reconcile the dashboard KPIs with the refreshed analysis.
7.  Update the reporting period and documentation.
8.  Save a dated copy when a historical reporting snapshot is required.

The current workbook should be treated as a prepared reporting workbook.
Do not assume that every sheet or chart automatically refreshes when
source records are changed; verify the refresh behavior in Excel.

------------------------------------------------------------------------

## 📁 12. Related Documentation

  ---------------------------------------------------------------------------------
  Document                                      Purpose
  --------------------------------------------- -----------------------------------
  `01_Project_Overview.md`                      Project background, objectives, and
                                                scope

  `02_Data_Dictionary.md`                       Source tables, columns, and
                                                candidate relationships

  `03_Methodology.md`                           Data preparation and analysis
                                                methodology

  `04_KPI_Definitions_and_Validation.md`        KPI formulas, filters, and
                                                validation rules

  `05_Dashboard_Guide.md`                       Dashboard navigation and
                                                interpretation

  `06_Business_Questions_and_Insights.md`       Business questions and
                                                evidence-based findings

  `07_Limitations_and_Future_Improvements.md`   Project limitations and possible
                                                extensions
  ---------------------------------------------------------------------------------

------------------------------------------------------------------------

::: {align="center"}
### ⚙️ Reliable Business Intelligence Starts with a Clear Methodology

**Data Understanding • Preparation • Analysis • Validation •
Visualization**
:::

