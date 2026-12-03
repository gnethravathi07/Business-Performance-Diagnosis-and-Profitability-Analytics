# Business Performance Diagnosis & Profitability Analytics

## 1. Project Overview

Business Performance Diagnosis & Profitability Analytics is an end-to-end business analytics project focused on evaluating an organization's sales performance, financial health, product profitability, customer performance, and operational efficiency.

The project uses transactional sales data, return records, business targets, and supporting business dimensions to investigate performance across different periods, products, customers, regions, sales channels, and order statuses.

The analysis combines Python, SQL, and Microsoft Excel to transform raw business data into measurable performance indicators, identify areas of concern, and provide business insights to support management decision-making.

The project covers the period from January 2023 to September 2026.

---

## 2. Business Requirement

The business requires a consolidated view of its overall performance to understand whether revenue, profitability, and sales operations are meeting expectations.

Although sales transactions are being generated, management needs greater visibility into the factors influencing business performance.

The key requirement is to move beyond basic sales reporting and investigate the underlying reasons behind revenue movements, profitability differences, discount performance, product returns, and operational outcomes.

The business requires an analytical solution that can:

- Monitor overall revenue and financial performance.
- Understand changes in revenue over time.
- Evaluate gross and operating profitability.
- Identify profitable and underperforming products and categories.
- Understand the relationship between discounts and profit margins.
- Evaluate customer, regional, city, and sales channel performance.
- Compare actual revenue against business targets.
- Monitor completed and cancelled orders.
- Investigate product returns and associated refund exposure.
- Present the results through interactive dashboards for business monitoring.

## 3. Business Problems Addressed

The project investigates the following business problems.

### 3.1 Revenue Performance

Management needs to understand how revenue is performing over time and identify the areas contributing to changes in overall sales.

**Questions investigated:**
- How much gross sales and net revenue does the business generate?
- How is revenue changing monthly and quarterly?
- Which regions and cities contribute the highest revenue?
- Which product categories and sales channels generate the most revenue?
- Is revenue growing or declining compared with the previous year?
- Are actual revenues meeting monthly business targets?

### 3.2 Profitability Performance

High revenue does not necessarily indicate strong profitability. The business needs to understand how much profit remains after accounting for costs and operating expenses.

**Questions investigated:**
- What are the total gross profit and operating profit?
- What are the gross and operating profit margins?
- Which product categories generate stronger profit margins?
- Which products contribute the most to operating profit?
- Are any orders generating negative operating profit?
- How do discount levels relate to operating profit margins?
- How is revenue distributed across costs and operating profit?

### 3.3 Customer and Product Performance

The business needs to identify important customer and product segments to understand where revenue and profitability are concentrated.

**Questions investigated:**
- How many customers are represented in the business dataset?
- Which products and categories contribute most to revenue?
- Which products generate the highest operating profit?
- How does product performance vary across regions?
- Which products and customer segments require further investigation?

### 3.4 Sales Operations and Order Performance

Management needs visibility into order completion and cancellation patterns to evaluate operational performance.

**Questions investigated:**
- How many orders are completed and cancelled?
- What proportion of orders are cancelled?
- How do order statuses change over time?
- Are there noticeable differences in order outcomes across reporting periods?

### 3.5 Returns and Refund Performance

Product returns create financial exposure and may indicate potential problems related to product quality, fulfilment, or customer expectations.

**Questions investigated:**
- How many products have been returned?
- What is the overall return rate?
- How much money has been refunded?
- Which return reasons occur most frequently?
- Which products and product categories have higher return activity?
- What is the average refund amount per return?
- How significant are refunds compared with completed-order revenue?

---

## 4. Dataset Overview

The project uses eight interconnected datasets containing transactional information and supporting business dimensions.

| Dataset | Records | Business Information |
|---|---:|---|
| fact_sales | 75,000 | Sales transactions and financial measures |
| fact_returns | 3,163 | Product returns and refund information |
| fact_targets | 540 | Monthly revenue and profit targets |
| dim_customers | 4,000 | Customer details |
| dim_products | 400 | Product and category information |
| dim_regions | 12 | Regional and geographical information |
| dim_salespersons | 96 | Salesperson information |
| dim_date | 1,369 | Calendar and reporting attributes |

**Reporting period:** January 2023 – September 2026.

### Main data areas

**Sales data:** Order information, order dates, order statuses, gross sales, discounts, net revenue, cost of goods sold, gross profit and operating profit.

**Returns data:** Return identifiers, order references, products, return dates, return reasons and refund amounts.

**Target data:** Monthly revenue targets and profit targets by region.

**Dimension data:** Customer, product, regional, salesperson and calendar attributes used to support detailed analysis.

---

## 5. Analytical Methodology — What We Performed

The project was completed through three major analytical stages.

### Stage 1: Python-Based Data Analysis

Python was used to understand, prepare, validate, and investigate the business datasets before developing the final reporting solution.

**Step 1 — Data Understanding**

- Loaded the eight datasets.
- Examined dataset dimensions, column names, and data types.
- Reviewed the structure and relationships between datasets.
- Identified the main transaction and business attributes.

**Step 2 — Data Quality Audit**

- Checked missing values.
- Investigated duplicate records.
- Reviewed inconsistent data types.
- Examined invalid and inconsistent values.
- Performed data consistency and validation checks.

**Step 3 — Data Cleaning**

- Prepared datasets for analysis.
- Addressed identified data-quality issues.
- Standardized relevant data fields.
- Validated important identifiers and transaction attributes.

**Step 4 — Feature Engineering**

- Prepared additional analytical attributes. 
- Created useful date-related fields.
- Prepared business measures and segmentation fields.
- Organized data for revenue, profitability, and operational analysis.

**Step 5 — Exploratory Data Analysis**

- Analyzed sales and revenue distributions.
- Examined order status patterns.
- Investigated product and customer performance.
- Compared regional and category performance.
- Examined financial measures and business trends.

**Step 6 — Revenue Diagnostics**

- Evaluated revenue performance across reporting periods.
- Investigated product, region, customer, and channel contributions.
- Compared revenue performance across periods.
- Examined actual revenue against business targets.

**Step 7 — Profitability Diagnostics**

- Analyzed gross profit and operating profit.
- Evaluated profit margins.
- Investigated profitability by product and category.
- Examined loss-making orders.
- Evaluated the relationship between discount levels and operating margins.

**Step 8 — Customer, Product and Regional Analysis**

- Investigated customer performance.
- Identified important product contributors.
- Compared product and category performance.
- Examined geographical revenue distribution.

**Step 9 — Statistical Analysis**

- Performed statistical investigations of selected business measures.
- Examined distributions, variations, and relationships between business variables.
- Used analytical findings to support business interpretation.

### Stage 2: SQL-Based Business Analysis

SQL was used to organize the business data and calculate performance measures through structured queries.

The analytical work included:

**Database design and preparation**
- Designed the database structure.
- Created the required tables.
- Loaded the business datasets.
- Validated table structures and data.

**Data validation**
- Checked record counts.
- Examined missing and duplicate identifiers.
- Validated relationships between business tables.
- Investigated inconsistencies in important business fields.

**Business performance analysis**
- Used joins to combine transactional and dimension data.
- Applied GROUP BY and aggregate functions for KPI calculations.
- Used CASE WHEN for conditional business classifications.
- Used CTEs and subqueries to structure analytical calculations.
- Applied window functions for selected ranking and comparative analysis.

**SQL business analysis covered:**
- Revenue and sales performance.
- Product and category profitability.
- Customer and regional analysis.
- Order status analysis.
- Discount performance.
- Returns and refunds.
- Actual versus target performance.

The SQL analysis provides a structured way to investigate business questions and independently validate important measures.

### Stage 3: Excel-Based Business Intelligence Dashboard

Microsoft Excel was used to transform the prepared business data and analytical results into an interactive dashboard solution.

**Data preparation using Power Query**

- Imported the original business datasets.
- Merged relevant dimension attributes with transactional data.
- Prepared product, category, regional and customer-level reporting fields.
- Created grouped summaries for business analysis.
- Aggregated actual sales performance at the appropriate monthly and regional levels before comparing it with targets to avoid duplicating target values across individual transactions.
- Prepared return summaries for product, category, and reason analysis.

**KPI development**

Calculated and displayed important measures such as:

- Gross Sales
- Net Revenue
- Gross Profit
- Operating Profit
- Gross Profit Margin
- Operating Profit Margin
- Revenue Growth
- Average Order Value
- Average Discount Rate
- Total Returns
- Return Rate
- Refund Amount
- Average Refund per Return
- Cancelled Orders

**Dashboard development**

Built PivotTables and PivotCharts to summarize business performance across multiple dimensions.

Used slicers, filters, interactive charts, KPI cards, conditional formatting, and worksheet navigation to make the dashboards easier to explore.

---

## 6. Dashboard Implementation

Four interactive dashboards were developed to address different management requirements.

### Dashboard 1 — Executive Overview

**Business purpose:** Provide management with a consolidated view of overall business performance.

**What we implemented:**
- Overall order and order-status KPIs.
- Net revenue and operating profit KPIs.
- Operating profit margin.
- Monthly revenue and profit trends.
- Order status distribution.
- Revenue contribution by sales channel.
- Revenue contribution by region.
- Actual versus target revenue comparison.

**Business value:** Provides a high-level performance summary and helps management identify areas requiring further investigation.

### Dashboard 2 — Revenue & Growth

**Business purpose:** Understand revenue movements and identify the major contributors to sales performance.

**What we implemented:**
- Gross sales and net revenue KPIs.
- Revenue growth comparison.
- Average order value.
- Total customer count.
- Average discount rate.
- Quarterly revenue trend.
- Monthly revenue heatmap.
- Revenue by product category.
- Top-performing cities.
- Actual versus target revenue analysis.

**Business value:** Helps identify revenue patterns, geographical contributions, and areas where sales performance may need attention.

### Dashboard 3 — Profitability & Product Analysis

**Business purpose:** Investigate whether business revenue is translating into sustainable profitability.

**What we implemented:**
- Gross profit and operating profit KPIs.
- Gross and operating profit margins.
- Average discount rate.
- Loss-making order analysis.
- Operating margin by product category.
- Gross profit versus operating profit by category.
- Top-performing products by operating profit.
- Cost composition analysis.
- Discount impact on operating margin.

**Business value:** Helps management evaluate profitability beyond revenue and identify products, categories, and discount levels that require attention.

### Dashboard 4 — Sales Operations & Returns

**Business purpose:** Monitor operational outcomes and understand the financial impact of product returns.

**What we implemented:**
- Total returns.
- Refund amount.
- Return rate.
- Cancelled orders.
- Refund-to-revenue ratio.
- Average refund per return.
- Quarterly returns trend.
- Returns by reason.
- Product-level return analysis.
- Product-category refund and return analysis.
- Quarterly order status analysis.

**Business value:** Provides visibility into order outcomes, return behaviour, and refund exposure.

---

## 7. Key Business Performance Results

The completed analysis produced the following overall business measures.

| Business Metric | Calculated Result |
|---|---:|
| Total Orders | 75,000 |
| Completed Orders | 65,554 |
| Cancelled Orders | 9,446 |
| Gross Sales | ₹2.60 Billion |
| Net Revenue | ₹2.34 Billion |
| Gross Profit | ₹617.32 Million |
| Operating Profit | ₹566.78 Million |
| Gross Profit Margin | 26.37% |
| Operating Profit Margin | 24.21% |
| Total Returns | 3,163 |
| Refund Amount | ₹93.51 Million |
| Return Rate | 4.22% |
| Average Refund per Return | ₹29,562.49 |

### Additional analytical findings

- Revenue for January–September 2026 was approximately 1.19% lower than January–September 2025.
- Average Order Value for completed orders was ₹31,242.02.
- The return rate was calculated against total orders.
- Refund-to-revenue analysis was used to evaluate refund exposure relative to completed-order net revenue.
- Discount analysis examined how operating margins varied across different discount bands.

---

## 8. Business Outcome

The project provides an integrated analytical view of financial performance, sales trends, product profitability, customer and regional contributions, order outcomes, and product returns.

By combining Python, SQL, and Excel, the analysis moves from raw transactional data to structured business measures and interactive performance reporting.

The resulting solution enables business stakeholders to:

- Monitor overall business performance.
- Investigate revenue and profitability changes.
- Understand product and category contributions.
- Evaluate sales against business targets.
- Identify operational issues related to cancellations and returns.
- Monitor refunds and their financial impact.
- Explore performance across different reporting dimensions.

The project demonstrates how structured data analysis and business intelligence reporting can support evidence-based management decisions.
