::: {align="center"}
# 🗂️ Data Dictionary

### Business Performance Diagnosis & Profitability Analytics

![Data](https://img.shields.io/badge/Source-9%20Tables-2563EB?style=for-the-badge)
![Records](https://img.shields.io/badge/Sales%20Records-75%2C000-16A34A?style=for-the-badge)
![Format](https://img.shields.io/badge/Format-CSV%20%7C%20Excel-217346?style=for-the-badge)

**A field-level reference for the nine source tables used in the
project.**
:::

------------------------------------------------------------------------

## 📌 1. Purpose

This document describes the structure and intended analytical role of
each source table used in the **Business Performance Diagnosis &
Profitability Analytics** project.

The dataset contains transaction facts and supporting dimensions for
analyzing sales, revenue, profitability, customers, products, regions,
salespeople, targets, and returns.

> **Documentation note:** Table names, column names, sample values, row
> counts, and the supplied table descriptions were checked against the
> project workbook. Field explanations below are written from the
> available column names and sample values. Where the source does not
> define a formal business rule, the explanation should be treated as an
> interpretation of the field name---not an independently verified
> calculation rule.

------------------------------------------------------------------------

## 📊 2. Dataset Summary

  ----------------------------------------------------------------------------------------------
             \# Source Table                Rows\*       Columns Table Type  Analytical Role
  ------------- -------------------- ------------- ------------- ----------- -------------------
              1 `fact_sales`                75,000            19 Fact        Transaction-level
                                                                             sales and order
                                                                             performance

              2 `fact_returns`               3,163             9 Fact        Returns, reasons,
                                                                             and refund values

              3 `fact_targets`                 540             5 Fact        Monthly revenue and
                                                                             profit targets by
                                                                             region

              4 `dim_date`                   1,369             9 Dimension   Calendar and date
                                                                             analysis

              5 `dim_customers`              4,000             6 Dimension   Customer attributes
                                                                             and segmentation

              6 `dim_products`                 400             7 Dimension   Product hierarchy,
                                                                             pricing, and
                                                                             standard cost

              7 `dim_regions`                   12             4 Dimension   Geographic
                                                                             hierarchy

              8 `dim_salespersons`              96             5 Dimension   Sales
                                                                             representative
                                                                             attributes

              9 `data_dictionary`                8             2 Reference   Supplied table
                                                                             descriptions
  ----------------------------------------------------------------------------------------------

\*Row counts exclude the header row. The `data_dictionary` contains
eight table-description records.

------------------------------------------------------------------------

## 🧱 3. Table Classification

### 🔵 Fact Tables

Fact tables store business events or measurable values.

  -----------------------------------------------------------------------
  Table                   Business Process        Measures / Values
  ----------------------- ----------------------- -----------------------
  `fact_sales`            Sales transactions and  Quantity, sales,
                          orders                  discounts, revenue,
                                                  costs, profit

  `fact_returns`          Product returns         Refund amount

  `fact_targets`          Business target setting Revenue target, profit
                                                  target
  -----------------------------------------------------------------------

### 🟢 Dimension Tables

Dimension tables provide descriptive context for analyzing fact records.

  Table                Descriptive Context
  -------------------- ---------------------------------------------------
  `dim_date`           Calendar periods and date attributes
  `dim_customers`      Customer segment, industry, region, signup date
  `dim_products`       Product category, subcategory, brand, price, cost
  `dim_regions`        Region, state, and city
  `dim_salespersons`   Salesperson, assigned region, experience, team

### 🟣 Reference Table

  -----------------------------------------------------------------------
  Table                               Purpose
  ----------------------------------- -----------------------------------
  `data_dictionary`                   Provides a description for each
                                      supplied source table

  -----------------------------------------------------------------------

------------------------------------------------------------------------

## 💰 4. `fact_sales` --- Transaction-Level Sales Facts

**Supplied description:** Transaction-level sales/order facts\
**Rows:** 75,000\
**Columns:** 19\
**Role:** Main transaction table for sales, order, revenue, cost, and
profit analysis.

  -----------------------------------------------------------------------
  Column                  Description             Example / Format
  ----------------------- ----------------------- -----------------------
  `Order_ID`              Unique identifier for   `O0000001`
                          an order record         

  `Order_Date`            Date associated with    `2023-12-11`
                          the order               

  `Customer_ID`           Identifier linking the  `C01756`
                          order to a customer     

  `Product_ID`            Identifier linking the  `P0369`
                          order to a product      

  `Region_ID`             Identifier linking the  `R12`
                          order to a region       

  `Salesperson_ID`        Identifier linking the  `S012`
                          order to a salesperson  

  `Sales_Channel`         Channel through which   Direct Sales
                          the sale was recorded   

  `Quantity`              Quantity recorded for   2
                          the order line          

  `Unit_Price`            Price per unit recorded 19,906.33
                          in the transaction      

  `Discount_Pct`          Discount                0.1347
                          percentage/rate         
                          recorded for the        
                          transaction             

  `Gross_Sales`           Gross sales value       39,812.67
                          before the recorded     
                          discount                

  `Discount_Amount`       Monetary discount       947.80
                          amount                  

  `Net_Revenue`           Revenue value after the 6,088.72
                          recorded discount       

  `COGS`                  Cost of goods sold      4,806.53
                          associated with the     
                          transaction             

  `Gross_Profit`          Gross profit value      1,282.20
                          recorded for the        
                          transaction             

  `Shipping_Cost`         Shipping cost           145.31
                          associated with the     
                          transaction             

  `Operating_Profit`      Operating profit value  1,136.89
                          recorded for the        
                          transaction             

  `Payment_Method`        Payment method recorded Debit Card
                          for the order           

  `Order_Status`          Status recorded for the Completed
                          order                   
  -----------------------------------------------------------------------

**Primary analytical uses:** - Order volume and order-status analysis -
Gross sales and net revenue analysis - Discount analysis - COGS and
gross profit analysis - Operating profit and margin analysis -
Sales-channel, customer, product, regional, and salesperson analysis

**Interpretation caution:** Confirm the workbook's filters and
calculation logic before aggregating financial fields. In particular,
distinguish completed orders from cancelled orders when reporting
recognized sales performance.

------------------------------------------------------------------------

## ↩️ 5. `fact_returns` --- Returns and Refund Facts

**Supplied description:** Returned orders, reasons and refund values\
**Rows:** 3,163\
**Columns:** 9\
**Role:** Supports post-sales analysis of returns and refunds.

  -----------------------------------------------------------------------
  Column                  Description             Example / Format
  ----------------------- ----------------------- -----------------------
  `Return_ID`             Identifier for a return `RET000001`
                          record                  

  `Order_ID`              Order associated with   `O0000015`
                          the return              

  `Order_Date`            Original order date     `2026-07-25`
                          recorded with the       
                          return                  

  `Product_ID`            Product associated with `P0075`
                          the return              

  `Customer_ID`           Customer associated     `C03708`
                          with the return         

  `Region_ID`             Region associated with  `R06`
                          the return              

  `Return_Date`           Date the return was     `2026-08-12`
                          recorded                

  `Return_Reason`         Reason recorded for the Damaged
                          return                  

  `Refund_Amount`         Refund value recorded   15,446.65
                          for the return          
  -----------------------------------------------------------------------

**Primary analytical uses:** - Total return-record analysis - Refund
amount analysis - Return-reason distribution - Product and category
return analysis - Customer and regional return analysis - Return timing
analysis

**Relationship note:** `Order_ID`, `Product_ID`, `Customer_ID`, and
`Region_ID` provide fields for connecting return records to related
business data. Validate matching keys and duplicate behavior before
joining or calculating rates.

------------------------------------------------------------------------

## 🎯 6. `fact_targets` --- Monthly Target Facts

**Supplied description:** Monthly revenue and profit targets by region\
**Rows:** 540\
**Columns:** 5\
**Role:** Supports actual-versus-target performance analysis.

  -----------------------------------------------------------------------
  Column                  Description             Example / Format
  ----------------------- ----------------------- -----------------------
  `Target_ID`             Identifier for a target `T00001`
                          record                  

  `Month_Start`           Start date of the       `2023-01-01`
                          target month            

  `Region_ID`             Region associated with  `R01`
                          the target              

  `Revenue_Target`        Revenue target value    4,020,333.32
                          for the region and      
                          month                   

  `Profit_Target`         Profit target value for 714,828.89
                          the region and month    
  -----------------------------------------------------------------------

**Primary analytical uses:** - Actual revenue versus revenue target -
Actual profit versus profit target - Target achievement percentage -
Monthly and regional target comparisons - Performance variance analysis

**Relationship note:** The target table is organized by month and
region. Aggregate actuals to the same month and region level before
comparing them with targets to avoid mismatched granularity or
duplicated target values.

------------------------------------------------------------------------

## 📅 7. `dim_date` --- Calendar Dimension

**Supplied description:** Calendar/date dimension\
**Rows:** 1,369\
**Columns:** 9\
**Role:** Provides calendar attributes for time-based analysis.

  -----------------------------------------------------------------------
  Column                  Description             Example / Format
  ----------------------- ----------------------- -----------------------
  `Date`                  Calendar date           `2023-01-01`

  `Date_ID`               Numeric date key in     `20230101`
                          YYYYMMDD format         

  `Year`                  Calendar year           `2023`

  `Quarter`               Calendar quarter        `Q1`

  `Month_No`              Numeric month           `1`

  `Month_Name`            Month name              January

  `Year_Month`            Year-month label        `2023-01`

  `Weekday`               Day name                Sunday

  `Is_Weekend`            Indicates whether the   TRUE / FALSE
                          date is a weekend       
  -----------------------------------------------------------------------

**Primary analytical uses:** - Daily, monthly, quarterly, and yearly
trends - Month-over-month and year-over-year comparisons - Weekday
versus weekend analysis - Time-based dashboard filtering

**Relationship note:** `Date` can be matched with the date fields in the
fact tables. Confirm data types and date coverage before creating
relationships.

------------------------------------------------------------------------

## 👥 8. `dim_customers` --- Customer Dimension

**Supplied description:** Customer attributes and segmentation\
**Rows:** 4,000\
**Columns:** 6\
**Role:** Adds customer context to transaction analysis.

  Column            Description                             Example / Format
  ----------------- --------------------------------------- ------------------
  `Customer_ID`     Customer identifier                     `C00001`
  `Customer_Name`   Customer name/label                     Customer 1
  `Segment`         Customer business segment               Consumer
  `Industry`        Industry associated with the customer   Education
  `Region_ID`       Region associated with the customer     `R05`
  `Signup_Date`     Customer signup date                    `2020-08-28`

**Primary analytical uses:** - Customer count and customer
distribution - Segment-level revenue analysis - Industry-level
performance - Regional customer analysis - Customer signup-period
analysis

**Relationship note:** `Customer_ID` is the customer identifier used in
`fact_sales` and `fact_returns`.

------------------------------------------------------------------------

## 🛍️ 9. `dim_products` --- Product Dimension

**Supplied description:** Product hierarchy, pricing and standard cost\
**Rows:** 400\
**Columns:** 7\
**Role:** Provides product-level descriptive and cost information.

  Column           Description                    Example / Format
  ---------------- ------------------------------ ------------------
  `Product_ID`     Product identifier             `P0001`
  `Category`       Main product category          Technology
  `Subcategory`    Product subcategory            Laptops
  `Brand`          Product brand                  Orbit
  `Product_Name`   Product name/label             Nexa Laptops 1
  `List_Price`     Listed price for the product   20,645.44
  `Unit_Cost`      Standard cost per unit         13,091.45

**Primary analytical uses:** - Product and category sales analysis -
Subcategory and brand comparisons - Product-level revenue contribution -
Product cost and profitability investigation - Return analysis by
product and category

**Relationship note:** `Product_ID` is used to connect product
attributes with sales and return records.

------------------------------------------------------------------------

## 🌍 10. `dim_regions` --- Geographic Dimension

**Supplied description:** Geographic hierarchy\
**Rows:** 12\
**Columns:** 4\
**Role:** Provides geographic context for sales, targets, customers, and
returns.

  Column        Description                        Example / Format
  ------------- ---------------------------------- ------------------
  `Region_ID`   Region identifier                  `R01`
  `Region`      Broad region name                  South
  `State`       State associated with the record   Karnataka
  `City`        City associated with the record    Bengaluru

**Primary analytical uses:** - Regional revenue and profit analysis -
State and city comparisons - Regional target achievement - Customer and
return distribution by geography

**Relationship note:** `Region_ID` is present in multiple fact and
dimension tables and can be used as a geographic linking field. Check
the intended relationship paths to avoid ambiguous joins.

------------------------------------------------------------------------

## 🧑‍💼 11. `dim_salespersons` --- Salesperson Dimension

**Supplied description:** Sales representative attributes\
**Rows:** 96\
**Columns:** 5\
**Role:** Provides sales-team context for transaction analysis.

  Column               Description                              Example / Format
  -------------------- ---------------------------------------- ------------------
  `Salesperson_ID`     Salesperson identifier                   `S001`
  `Salesperson_Name`   Salesperson name/label                   Sales Rep 1
  `Region_ID`          Region associated with the salesperson   `R01`
  `Experience_Years`   Recorded years of experience             12
  `Team`               Team classification                      Retail

**Primary analytical uses:** - Salesperson-level revenue and profit
analysis - Team performance comparisons - Regional sales-team analysis -
Performance analysis by experience

**Relationship note:** `Salesperson_ID` links salesperson attributes to
sales transactions.

------------------------------------------------------------------------

## 📖 12. `data_dictionary` --- Source Table Reference

**Rows:** 8\
**Columns:** 2\
**Role:** Provides the source-level description of each business table.

  Column          Description
  --------------- ---------------------------------------------
  `Table`         Name of the source table
  `Description`   Supplied description of the table's purpose

The supplied descriptions are:

  Table                Supplied Description
  -------------------- ----------------------------------------------
  `fact_sales`         Transaction-level sales/order facts
  `dim_customers`      Customer attributes and segmentation
  `dim_products`       Product hierarchy, pricing and standard cost
  `dim_regions`        Geographic hierarchy
  `dim_salespersons`   Sales representative attributes
  `fact_targets`       Monthly revenue and profit targets by region
  `fact_returns`       Returned orders, reasons and refund values
  `dim_date`           Calendar/date dimension

------------------------------------------------------------------------

## 🔗 13. Key Fields & Relationship Reference

The following fields are available as potential relationship keys based
on their names and their occurrence in the source tables.

  ----------------------------------------------------------------------------
  From Table        Field              Related Table        Field
  ----------------- ------------------ -------------------- ------------------
  `fact_sales`      `Customer_ID`      `dim_customers`      `Customer_ID`

  `fact_sales`      `Product_ID`       `dim_products`       `Product_ID`

  `fact_sales`      `Region_ID`        `dim_regions`        `Region_ID`

  `fact_sales`      `Salesperson_ID`   `dim_salespersons`   `Salesperson_ID`

  `fact_sales`      `Order_Date`       `dim_date`           `Date`

  `fact_returns`    `Order_ID`         `fact_sales`         `Order_ID`

  `fact_returns`    `Product_ID`       `dim_products`       `Product_ID`

  `fact_returns`    `Customer_ID`      `dim_customers`      `Customer_ID`

  `fact_returns`    `Region_ID`        `dim_regions`        `Region_ID`

  `fact_targets`    `Region_ID`        `dim_regions`        `Region_ID`

  `fact_targets`    `Month_Start`      `dim_date`           `Date`
  ----------------------------------------------------------------------------

> ⚠️ These are candidate relationships inferred from matching field
> names. Before implementing a data model, validate uniqueness on
> dimension keys, referential integrity, date coverage, and the intended
> relationship cardinality. Do not assume every candidate relationship
> is one-to-many without checking the data.

------------------------------------------------------------------------

## 🧮 14. Important Measures & Calculation Considerations

The source includes several monetary and operational fields. The
following distinctions are important when building reports:

  -------------------------------------------------------------------------------
  Measure                 Source Field(s)                 Interpretation
  ----------------------- ------------------------------- -----------------------
  Gross Sales             `fact_sales.Gross_Sales`        Sales value before
                                                          recorded discount

  Discount Amount         `fact_sales.Discount_Amount`    Recorded monetary
                                                          discount

  Net Revenue             `fact_sales.Net_Revenue`        Revenue after recorded
                                                          discount

  COGS                    `fact_sales.COGS`               Cost of goods sold

  Gross Profit            `fact_sales.Gross_Profit`       Gross profit recorded
                                                          in the sales table

  Shipping Cost           `fact_sales.Shipping_Cost`      Recorded shipping cost

  Operating Profit        `fact_sales.Operating_Profit`   Operating profit
                                                          recorded in the sales
                                                          table

  Refund Amount           `fact_returns.Refund_Amount`    Refund value recorded
                                                          in the returns table

  Revenue Target          `fact_targets.Revenue_Target`   Monthly regional
                                                          revenue target

  Profit Target           `fact_targets.Profit_Target`    Monthly regional profit
                                                          target
  -------------------------------------------------------------------------------

### Validation reminders

-   Confirm whether sales measures should be filtered to
    `Order_Status = Completed` for each KPI.
-   Do not treat cancelled-order values as completed sales revenue.
-   Do not deduct refunds from net revenue a second time if the chosen
    revenue measure already accounts for them.
-   Define the denominator before calculating return rate, refund ratio,
    or target achievement.
-   Align actual and target measures to the same reporting period and
    region.
-   Check whether totals are additive at the selected reporting grain.

------------------------------------------------------------------------

## ✅ 15. Data Understanding Checklist

Use this checklist before extending the analysis or refreshing the
dashboard.

-   [ ] Confirm row counts for all nine source tables.
-   [ ] Review column names and data types.
-   [ ] Check missing values in key fields.
-   [ ] Check duplicate identifiers in dimension tables.
-   [ ] Validate uniqueness of `Order_ID`, `Return_ID`, and `Target_ID`
    where expected.
-   [ ] Check fact-to-dimension key matching.
-   [ ] Validate date formats and date coverage.
-   [ ] Review order-status values.
-   [ ] Check monetary fields for unexpected negative or extreme values.
-   [ ] Validate KPI formulas and aggregation logic.
-   [ ] Confirm that target comparisons use matching month and region
    levels.

------------------------------------------------------------------------

## 📁 16. Source Workbook

The original source tables are organized in one Excel workbook, with
each table stored on a separate worksheet:

`Business_Performance_All_9_Tables.xlsx`

The workbook contains:

-   `dim_date`
-   `fact_sales`
-   `dim_regions`
-   `dim_salespersons`
-   `data_dictionary`
-   `fact_targets`
-   `dim_customers`
-   `fact_returns`
-   `dim_products`

------------------------------------------------------------------------

::: {align="center"}
### 📊 A clear data dictionary supports reliable analysis.

**Data Understanding • Data Modeling • KPI Development • Business
Intelligence**
:::

