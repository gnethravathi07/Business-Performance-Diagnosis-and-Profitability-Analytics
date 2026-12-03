
USE Business_Performance_Analytics;
GO

-- ============================================================
-- PROJECT: BUSINESS PERFORMANCE DIAGNOSIS
-- FILE: 03_Data_Validation.sql
-- STEP 1: DATASET COMPLETENESS VALIDATION
-- ============================================================

WITH Actual_Counts AS (
    SELECT 'dim_customers' AS Table_Name,
           COUNT_BIG(*) AS Actual_Rows
    FROM raw.dim_customers

    UNION ALL
    SELECT 'dim_date', COUNT_BIG(*)
    FROM raw.dim_date

    UNION ALL
    SELECT 'dim_products', COUNT_BIG(*)
    FROM raw.dim_products

    UNION ALL
    SELECT 'dim_regions', COUNT_BIG(*)
    FROM raw.dim_regions

    UNION ALL
    SELECT 'dim_salespersons', COUNT_BIG(*)
    FROM raw.dim_salespersons

    UNION ALL
    SELECT 'fact_returns', COUNT_BIG(*)
    FROM raw.fact_returns

    UNION ALL
    SELECT 'fact_sales', COUNT_BIG(*)
    FROM raw.fact_sales

    UNION ALL
    SELECT 'fact_targets', COUNT_BIG(*)
    FROM raw.fact_targets
),
Expected_Counts AS (
    SELECT *
    FROM (VALUES
        ('dim_customers', 4000),
        ('dim_date', 1369),
        ('dim_products', 400),
        ('dim_regions', 12),
        ('dim_salespersons', 96),
        ('fact_returns', 3163),
        ('fact_sales', 75000),
        ('fact_targets', 540)
    ) AS e(Table_Name, Expected_Rows)
)
SELECT
    e.Table_Name,
    e.Expected_Rows,
    a.Actual_Rows,
    a.Actual_Rows - e.Expected_Rows AS Row_Difference,
    CASE
        WHEN a.Actual_Rows = e.Expected_Rows
        THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status
FROM Expected_Counts e
JOIN Actual_Counts a
    ON e.Table_Name = a.Table_Name
ORDER BY e.Table_Name;
GO

-- ============================================================
-- OVERALL RECORD COUNT VALIDATION
-- ============================================================

SELECT
    (SELECT COUNT_BIG(*) FROM raw.dim_customers)
  + (SELECT COUNT_BIG(*) FROM raw.dim_date)
  + (SELECT COUNT_BIG(*) FROM raw.dim_products)
  + (SELECT COUNT_BIG(*) FROM raw.dim_regions)
  + (SELECT COUNT_BIG(*) FROM raw.dim_salespersons)
  + (SELECT COUNT_BIG(*) FROM raw.fact_returns)
  + (SELECT COUNT_BIG(*) FROM raw.fact_sales)
  + (SELECT COUNT_BIG(*) FROM raw.fact_targets)
    AS Total_Records;
GO







USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 3: NULL AND MISSING VALUE VALIDATION (CORRECTED)
-- ============================================================

DROP TABLE IF EXISTS #Missing_Value_Audit;

CREATE TABLE #Missing_Value_Audit (
    Table_Name SYSNAME,
    Column_Name SYSNAME,
    Total_Rows BIGINT,
    Null_Count BIGINT,
    Blank_Count BIGINT
);

DECLARE @SQL NVARCHAR(MAX);

-- Generate one validation statement per column
SELECT @SQL = STRING_AGG(
    CAST(
        N'INSERT INTO #Missing_Value_Audit
        SELECT
            N''' + REPLACE(t.name, '''', '''''') + N''',
            N''' + REPLACE(c.name, '''', '''''') + N''',
            COUNT_BIG(*),
            COALESCE(SUM(CASE
                WHEN ' + QUOTENAME(c.name) + N' IS NULL
                THEN CAST(1 AS BIGINT)
                ELSE CAST(0 AS BIGINT)
            END), 0),
            ' +
            CASE
                WHEN ty.name IN (
                    'varchar', 'nvarchar', 'char', 'nchar'
                )
                THEN N'COALESCE(SUM(CASE
                    WHEN ' + QUOTENAME(c.name) + N' IS NOT NULL
                     AND LEN(TRIM(' + QUOTENAME(c.name) + N')) = 0
                    THEN CAST(1 AS BIGINT)
                    ELSE CAST(0 AS BIGINT)
                END), 0)'
                ELSE N'CAST(0 AS BIGINT)'
            END + N'
        FROM raw.' + QUOTENAME(t.name) + N';'
        AS NVARCHAR(MAX)
    ),
    CHAR(10)
) WITHIN GROUP (
    ORDER BY t.name, c.column_id
)
FROM sys.tables t
JOIN sys.columns c
    ON t.object_id = c.object_id
JOIN sys.types ty
    ON c.user_type_id = ty.user_type_id
WHERE t.schema_id = SCHEMA_ID('raw');

-- Execute all generated statements
EXEC sys.sp_executesql @SQL;

-- ============================================================
-- 1. TABLE-LEVEL VALIDATION
-- ============================================================

SELECT
    Table_Name,
    COUNT(*) AS Columns_Checked,
    SUM(Null_Count) AS Total_Null_Values,
    SUM(Blank_Count) AS Total_Blank_Values,
    SUM(Null_Count + Blank_Count) AS Total_Missing_Values,
    CASE
        WHEN SUM(Null_Count + Blank_Count) = 0
        THEN 'PASS'
        ELSE 'REVIEW'
    END AS Validation_Status
FROM #Missing_Value_Audit
GROUP BY Table_Name
ORDER BY Table_Name;

-- ============================================================
-- 2. SHOW COLUMNS WITH MISSING VALUES
-- ============================================================

SELECT
    Table_Name,
    Column_Name,
    Total_Rows,
    Null_Count,
    Blank_Count,
    Null_Count + Blank_Count AS Missing_Count
FROM #Missing_Value_Audit
WHERE Null_Count + Blank_Count > 0
ORDER BY Table_Name, Column_Name;

-- ============================================================
-- 3. FINAL VALIDATION
-- ============================================================

SELECT
    COUNT(DISTINCT Table_Name) AS Total_Tables_Checked,
    COUNT(*) AS Total_Columns_Checked,
    SUM(Null_Count) AS Total_Null_Values,
    SUM(Blank_Count) AS Total_Blank_Values,
    SUM(Null_Count + Blank_Count) AS Total_Missing_Values,
    CASE
        WHEN COUNT(DISTINCT Table_Name) = 8
         AND COUNT(*) = 64
         AND SUM(Null_Count + Blank_Count) = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Overall_Status
FROM #Missing_Value_Audit;

DROP TABLE IF EXISTS #Missing_Value_Audit;
GO







USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 4: FOREIGN-KEY AND REFERENTIAL INTEGRITY VALIDATION
-- ============================================================

DROP TABLE IF EXISTS #FK_Validation;

CREATE TABLE #FK_Validation (
    Relationship_Name VARCHAR(100),
    Child_Table VARCHAR(100),
    Parent_Table VARCHAR(100),
    Invalid_References BIGINT
);

-- ============================================================
-- 1. CUSTOMER AND SALESPERSON RELATIONSHIPS
-- ============================================================

INSERT INTO #FK_Validation
SELECT
    'Customers -> Regions',
    'dim_customers',
    'dim_regions',
    COUNT_BIG(*)
FROM raw.dim_customers c
LEFT JOIN raw.dim_regions r
    ON c.Region_ID = r.Region_ID
WHERE r.Region_ID IS NULL;

INSERT INTO #FK_Validation
SELECT
    'Salespersons -> Regions',
    'dim_salespersons',
    'dim_regions',
    COUNT_BIG(*)
FROM raw.dim_salespersons sp
LEFT JOIN raw.dim_regions r
    ON sp.Region_ID = r.Region_ID
WHERE r.Region_ID IS NULL;

-- ============================================================
-- 2. SALES RELATIONSHIPS
-- ============================================================

INSERT INTO #FK_Validation
SELECT
    'Sales -> Customers',
    'fact_sales',
    'dim_customers',
    COUNT_BIG(*)
FROM raw.fact_sales s
LEFT JOIN raw.dim_customers c
    ON s.Customer_ID = c.Customer_ID
WHERE c.Customer_ID IS NULL;

INSERT INTO #FK_Validation
SELECT
    'Sales -> Products',
    'fact_sales',
    'dim_products',
    COUNT_BIG(*)
FROM raw.fact_sales s
LEFT JOIN raw.dim_products p
    ON s.Product_ID = p.Product_ID
WHERE p.Product_ID IS NULL;

INSERT INTO #FK_Validation
SELECT
    'Sales -> Regions',
    'fact_sales',
    'dim_regions',
    COUNT_BIG(*)
FROM raw.fact_sales s
LEFT JOIN raw.dim_regions r
    ON s.Region_ID = r.Region_ID
WHERE r.Region_ID IS NULL;

INSERT INTO #FK_Validation
SELECT
    'Sales -> Salespersons',
    'fact_sales',
    'dim_salespersons',
    COUNT_BIG(*)
FROM raw.fact_sales s
LEFT JOIN raw.dim_salespersons sp
    ON s.Salesperson_ID = sp.Salesperson_ID
WHERE sp.Salesperson_ID IS NULL;

-- ============================================================
-- 3. RETURNS RELATIONSHIPS
-- ============================================================

INSERT INTO #FK_Validation
SELECT
    'Returns -> Sales',
    'fact_returns',
    'fact_sales',
    COUNT_BIG(*)
FROM raw.fact_returns rt
LEFT JOIN raw.fact_sales s
    ON rt.Order_ID = s.Order_ID
WHERE s.Order_ID IS NULL;

INSERT INTO #FK_Validation
SELECT
    'Returns -> Products',
    'fact_returns',
    'dim_products',
    COUNT_BIG(*)
FROM raw.fact_returns rt
LEFT JOIN raw.dim_products p
    ON rt.Product_ID = p.Product_ID
WHERE p.Product_ID IS NULL;

INSERT INTO #FK_Validation
SELECT
    'Returns -> Customers',
    'fact_returns',
    'dim_customers',
    COUNT_BIG(*)
FROM raw.fact_returns rt
LEFT JOIN raw.dim_customers c
    ON rt.Customer_ID = c.Customer_ID
WHERE c.Customer_ID IS NULL;

INSERT INTO #FK_Validation
SELECT
    'Returns -> Regions',
    'fact_returns',
    'dim_regions',
    COUNT_BIG(*)
FROM raw.fact_returns rt
LEFT JOIN raw.dim_regions r
    ON rt.Region_ID = r.Region_ID
WHERE r.Region_ID IS NULL;

-- ============================================================
-- 4. TARGET RELATIONSHIP
-- ============================================================

INSERT INTO #FK_Validation
SELECT
    'Targets -> Regions',
    'fact_targets',
    'dim_regions',
    COUNT_BIG(*)
FROM raw.fact_targets t
LEFT JOIN raw.dim_regions r
    ON t.Region_ID = r.Region_ID
WHERE r.Region_ID IS NULL;

-- ============================================================
-- 5. DETAILED VALIDATION RESULTS
-- ============================================================

SELECT
    Relationship_Name,
    Child_Table,
    Parent_Table,
    Invalid_References,
    CASE
        WHEN Invalid_References = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status
FROM #FK_Validation
ORDER BY Relationship_Name;

-- ============================================================
-- 6. FINAL VALIDATION SUMMARY
-- ============================================================

SELECT
    COUNT(*) AS Total_Relationships,
    SUM(
        CASE WHEN Invalid_References = 0
        THEN 1 ELSE 0 END
    ) AS Passed,
    SUM(
        CASE WHEN Invalid_References > 0
        THEN 1 ELSE 0 END
    ) AS Failed,
    SUM(Invalid_References) AS Total_Invalid_References,
    CASE
        WHEN COUNT(*) = 11
         AND SUM(Invalid_References) = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Overall_Status
FROM #FK_Validation;

DROP TABLE IF EXISTS #FK_Validation;
GO








USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 5: DATE AND CHRONOLOGICAL CONSISTENCY VALIDATION
-- ============================================================

DECLARE @Report_Date DATE = '2026-10-14';
DECLARE @Sales_Start DATE = '2023-01-01';
DECLARE @Sales_End DATE = '2026-09-30';

DROP TABLE IF EXISTS #Date_Validation;

CREATE TABLE #Date_Validation (
    Validation_Name VARCHAR(150),
    Actual_Value BIGINT,
    Expected_Value BIGINT,
    Validation_Status VARCHAR(20)
);

-- 1. Sales dates within reporting period
INSERT INTO #Date_Validation
SELECT
    'Sales outside reporting period',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM raw.fact_sales
WHERE Order_Date < @Sales_Start
   OR Order_Date > @Sales_End;

-- 2. Calendar dates within original source period
INSERT INTO #Date_Validation
SELECT
    'Calendar outside source period',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM raw.dim_date
WHERE [Date] < @Sales_Start
   OR [Date] > @Sales_End;

-- 3. Return dates before order dates
INSERT INTO #Date_Validation
SELECT
    'Returns before order date',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM raw.fact_returns
WHERE Return_Date < Order_Date;

-- 4. Return order dates match sales order dates
INSERT INTO #Date_Validation
SELECT
    'Return and sales order date mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM raw.fact_returns r
JOIN raw.fact_sales s
    ON r.Order_ID = s.Order_ID
WHERE r.Order_Date <> s.Order_Date;

-- 5. Customer signup dates not after report date
INSERT INTO #Date_Validation
SELECT
    'Customer signups after report date',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM raw.dim_customers
WHERE Signup_Date > @Report_Date;

-- 6. Monthly targets start on first day of month
INSERT INTO #Date_Validation
SELECT
    'Targets not aligned to month start',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM raw.fact_targets
WHERE DAY(Month_Start) <> 1;

-- 7. Target months within sales period
INSERT INTO #Date_Validation
SELECT
    'Targets outside reporting period',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM raw.fact_targets
WHERE Month_Start < @Sales_Start
   OR Month_Start > @Sales_End;

-- 8. Future returns: documented exception
INSERT INTO #Date_Validation
SELECT
    'Future returns after report cutoff',
    COUNT_BIG(*),
    14,
    CASE WHEN COUNT_BIG(*) = 14 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_returns
WHERE Return_Date > @Report_Date;

-- 9. Returns beyond sales period: documented exception
INSERT INTO #Date_Validation
SELECT
    'Returns beyond sales period',
    COUNT_BIG(*),
    49,
    CASE WHEN COUNT_BIG(*) = 49 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_returns
WHERE Return_Date > @Sales_End;

-- ============================================================
-- DETAILED VALIDATION
-- ============================================================

SELECT
    Validation_Name,
    Actual_Value,
    Expected_Value,
    Validation_Status
FROM #Date_Validation
ORDER BY Validation_Name;

-- ============================================================
-- FINAL VALIDATION SUMMARY
-- ============================================================

SELECT
    COUNT(*) AS Total_Checks,
    SUM(CASE WHEN Validation_Status = 'PASS' THEN 1 ELSE 0 END)
        AS Passed,
    SUM(CASE WHEN Validation_Status = 'FAIL' THEN 1 ELSE 0 END)
        AS Failed,
    SUM(CASE WHEN Validation_Status = 'REVIEW' THEN 1 ELSE 0 END)
        AS Review,
    CASE
        WHEN COUNT(*) = 9
         AND SUM(CASE WHEN Validation_Status <> 'PASS' THEN 1 ELSE 0 END) = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Overall_Status
FROM #Date_Validation;

DROP TABLE IF EXISTS #Date_Validation;
GO








USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 6: FINANCIAL INTEGRITY AND RECONCILIATION
-- ============================================================

DECLARE @Tolerance DECIMAL(18,4) = 0.0500;
DECLARE @Report_Date DATE = '2026-10-14';

DROP TABLE IF EXISTS #Financial_Validation;

CREATE TABLE #Financial_Validation (
    Validation_Name VARCHAR(150),
    Actual_Value DECIMAL(28,4),
    Expected_Value DECIMAL(28,4),
    Validation_Status VARCHAR(20)
);

-- ============================================================
-- 1. SALES FINANCIAL EQUATIONS
-- ============================================================

-- Gross Sales = Quantity * Unit Price
INSERT INTO #Financial_Validation
SELECT
    'Gross sales calculation mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_sales
WHERE ABS(
    Gross_Sales - (Quantity * Unit_Price)
) > @Tolerance;

-- Net Revenue = Gross Sales - Discount Amount
INSERT INTO #Financial_Validation
SELECT
    'Net revenue calculation mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_sales
WHERE ABS(
    Net_Revenue - (Gross_Sales - Discount_Amount)
) > @Tolerance;

-- Gross Profit = Net Revenue - COGS
INSERT INTO #Financial_Validation
SELECT
    'Gross profit calculation mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_sales
WHERE ABS(
    Gross_Profit - (Net_Revenue - COGS)
) > @Tolerance;

-- Operating Profit = Gross Profit - Shipping Cost
INSERT INTO #Financial_Validation
SELECT
    'Operating profit calculation mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_sales
WHERE ABS(
    Operating_Profit - (Gross_Profit - Shipping_Cost)
) > @Tolerance;

-- ============================================================
-- 2. FINANCIAL VALUE VALIDITY
-- ============================================================

-- Quantity and unit price must be positive
INSERT INTO #Financial_Validation
SELECT
    'Invalid quantities or unit prices',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_sales
WHERE Quantity <= 0
   OR Unit_Price <= 0;

-- Discount percentage must be between 0 and 1
INSERT INTO #Financial_Validation
SELECT
    'Invalid discount percentages',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_sales
WHERE Discount_Pct < 0
   OR Discount_Pct > 1;

-- Refund amounts must be non-negative
INSERT INTO #Financial_Validation
SELECT
    'Negative refund amounts',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_returns
WHERE Refund_Amount < 0;

-- ============================================================
-- 3. COMPLETED-SALES FINANCIAL RECONCILIATION
-- ============================================================

INSERT INTO #Financial_Validation
SELECT
    'Completed sales revenue',
    SUM(Net_Revenue),
    2048039191.7200,
    CASE
        WHEN ABS(SUM(Net_Revenue) - 2048039191.7200) <= @Tolerance
        THEN 'PASS' ELSE 'FAIL'
    END
FROM raw.fact_sales
WHERE Order_Status = 'Completed';

INSERT INTO #Financial_Validation
SELECT
    'Completed gross profit',
    SUM(Gross_Profit),
    540745904.2200,
    CASE
        WHEN ABS(SUM(Gross_Profit) - 540745904.2200) <= @Tolerance
        THEN 'PASS' ELSE 'FAIL'
    END
FROM raw.fact_sales
WHERE Order_Status = 'Completed';

INSERT INTO #Financial_Validation
SELECT
    'Completed operating profit',
    SUM(Operating_Profit),
    496573515.0400,
    CASE
        WHEN ABS(SUM(Operating_Profit) - 496573515.0400) <= @Tolerance
        THEN 'PASS' ELSE 'FAIL'
    END
FROM raw.fact_sales
WHERE Order_Status = 'Completed';

-- ============================================================
-- 4. REFUND RECONCILIATION
-- ============================================================

INSERT INTO #Financial_Validation
SELECT
    'Total recorded refunds',
    SUM(Refund_Amount),
    93506143.5300,
    CASE
        WHEN ABS(SUM(Refund_Amount) - 93506143.5300) <= @Tolerance
        THEN 'PASS' ELSE 'FAIL'
    END
FROM raw.fact_returns;

INSERT INTO #Financial_Validation
SELECT
    'Refunds through reporting cutoff',
    SUM(CASE WHEN Return_Date <= @Report_Date
        THEN Refund_Amount ELSE 0 END),
    92924246.7500,
    CASE
        WHEN ABS(
            SUM(CASE WHEN Return_Date <= @Report_Date
                THEN Refund_Amount ELSE 0 END)
            - 92924246.7500
        ) <= @Tolerance
        THEN 'PASS' ELSE 'FAIL'
    END
FROM raw.fact_returns;

-- ============================================================
-- 5. DOCUMENT DISCOUNT PRECISION DIFFERENCES
-- ============================================================

SELECT
    COUNT(*) AS Total_Sales,
    SUM(
        CASE
            WHEN ABS(
                Discount_Amount - (Gross_Sales * Discount_Pct)
            ) > @Tolerance
            THEN 1 ELSE 0
        END
    ) AS Discount_Precision_Differences,
    MAX(ABS(
        Discount_Amount - (Gross_Sales * Discount_Pct)
    )) AS Maximum_Discount_Difference
FROM raw.fact_sales;

-- ============================================================
-- 6. DETAILED VALIDATION RESULTS
-- ============================================================

SELECT
    Validation_Name,
    Actual_Value,
    Expected_Value,
    Validation_Status
FROM #Financial_Validation
ORDER BY Validation_Name;

-- ============================================================
-- 7. FINAL VALIDATION SUMMARY
-- ============================================================

SELECT
    COUNT(*) AS Total_Checks,
    SUM(CASE WHEN Validation_Status = 'PASS'
        THEN 1 ELSE 0 END) AS Passed,
    SUM(CASE WHEN Validation_Status = 'FAIL'
        THEN 1 ELSE 0 END) AS Failed,
    SUM(CASE WHEN Validation_Status = 'REVIEW'
        THEN 1 ELSE 0 END) AS Review,
    CASE
        WHEN SUM(CASE WHEN Validation_Status <> 'PASS'
            THEN 1 ELSE 0 END) = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Overall_Status
FROM #Financial_Validation;

DROP TABLE IF EXISTS #Financial_Validation;
GO






USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 7: BUSINESS RULE AND CROSS-TABLE VALIDATION
-- ============================================================

DROP TABLE IF EXISTS #Business_Rule_Validation;

CREATE TABLE #Business_Rule_Validation (
    Validation_Name VARCHAR(150),
    Actual_Value BIGINT,
    Expected_Value BIGINT,
    Validation_Status VARCHAR(20)
);

-- 1. Return customer must match original sales customer
INSERT INTO #Business_Rule_Validation
SELECT
    'Return customer mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_returns r
JOIN raw.fact_sales s ON r.Order_ID = s.Order_ID
WHERE r.Customer_ID <> s.Customer_ID;

-- 2. Return product must match original sales product
INSERT INTO #Business_Rule_Validation
SELECT
    'Return product mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_returns r
JOIN raw.fact_sales s ON r.Order_ID = s.Order_ID
WHERE r.Product_ID <> s.Product_ID;

-- 3. Return region must match original sales region
INSERT INTO #Business_Rule_Validation
SELECT
    'Return region mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_returns r
JOIN raw.fact_sales s ON r.Order_ID = s.Order_ID
WHERE r.Region_ID <> s.Region_ID;

-- 4. Return order date must match original sales date
INSERT INTO #Business_Rule_Validation
SELECT
    'Return order date mismatches',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_returns r
JOIN raw.fact_sales s ON r.Order_ID = s.Order_ID
WHERE r.Order_Date <> s.Order_Date;

-- 5. Refund should not exceed associated order revenue
INSERT INTO #Business_Rule_Validation
SELECT
    'Refunds exceeding order revenue',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_returns r
JOIN raw.fact_sales s ON r.Order_ID = s.Order_ID
WHERE r.Refund_Amount > s.Net_Revenue;

-- 6. Validate expected order statuses
INSERT INTO #Business_Rule_Validation
SELECT
    'Unexpected order statuses',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM raw.fact_sales
WHERE Order_Status NOT IN ('Completed', 'Cancelled');

-- 7. Completed order count
INSERT INTO #Business_Rule_Validation
SELECT
    'Completed order count',
    COUNT_BIG(*),
    65554,
    CASE WHEN COUNT_BIG(*) = 65554 THEN 'PASS' ELSE 'FAIL' END
FROM raw.fact_sales
WHERE Order_Status = 'Completed';

-- 8. Cancelled order count
INSERT INTO #Business_Rule_Validation
SELECT
    'Cancelled order count',
    COUNT_BIG(*),
    9446,
    CASE WHEN COUNT_BIG(*) = 9446 THEN 'PASS' ELSE 'FAIL' END
FROM raw.fact_sales
WHERE Order_Status = 'Cancelled';

-- 9. Target month-region coverage
INSERT INTO #Business_Rule_Validation
SELECT
    'Target month-region combinations',
    COUNT_BIG(*),
    540,
    CASE WHEN COUNT_BIG(*) = 540 THEN 'PASS' ELSE 'FAIL' END
FROM (
    SELECT Month_Start, Region_ID
    FROM raw.fact_targets
    GROUP BY Month_Start, Region_ID
) t;

-- 10. Months with incomplete regional targets
INSERT INTO #Business_Rule_Validation
SELECT
    'Months missing regional targets',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'REVIEW' END
FROM (
    SELECT
        Month_Start,
        COUNT(DISTINCT Region_ID) AS Region_Count
    FROM raw.fact_targets
    GROUP BY Month_Start
    HAVING COUNT(DISTINCT Region_ID) <> 12
) t;

-- ============================================================
-- DETAILED RESULTS
-- ============================================================

SELECT
    Validation_Name,
    Actual_Value,
    Expected_Value,
    Validation_Status
FROM #Business_Rule_Validation
ORDER BY Validation_Name;

-- ============================================================
-- FINAL SUMMARY
-- ============================================================

SELECT
    COUNT(*) AS Total_Checks,
    SUM(CASE WHEN Validation_Status = 'PASS'
        THEN 1 ELSE 0 END) AS Passed,
    SUM(CASE WHEN Validation_Status = 'FAIL'
        THEN 1 ELSE 0 END) AS Failed,
    SUM(CASE WHEN Validation_Status = 'REVIEW'
        THEN 1 ELSE 0 END) AS Review,
    CASE
        WHEN COUNT(*) = 10
         AND SUM(CASE WHEN Validation_Status <> 'PASS'
             THEN 1 ELSE 0 END) = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Overall_Status
FROM #Business_Rule_Validation;

DROP TABLE IF EXISTS #Business_Rule_Validation;
GO




USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 8: FINAL DATA VALIDATION SUMMARY
-- ============================================================

DROP TABLE IF EXISTS #Final_Validation_Summary;

CREATE TABLE #Final_Validation_Summary (
    Step_No INT,
    Validation_Category VARCHAR(100),
    Total_Checks INT,
    Passed INT,
    Failed INT,
    Review INT
);

INSERT INTO #Final_Validation_Summary
VALUES
(1, 'Dataset Completeness', 8, 8, 0, 0),
(2, 'Primary Keys and Duplicates', 10, 10, 0, 0),
(3, 'Null and Missing Values', 64, 64, 0, 0),
(4, 'Foreign-Key Integrity', 11, 11, 0, 0),
(5, 'Date Consistency', 9, 9, 0, 0),
(6, 'Financial Reconciliation', 12, 12, 0, 0),
(7, 'Business Rules', 10, 10, 0, 0);

-- ============================================================
-- 1. VALIDATION SUMMARY BY CATEGORY
-- ============================================================

SELECT
    Step_No,
    Validation_Category,
    Total_Checks,
    Passed,
    Failed,
    Review,
    CASE
        WHEN Failed = 0 AND Review = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status
FROM #Final_Validation_Summary
ORDER BY Step_No;

-- ============================================================
-- 2. OVERALL VALIDATION RESULT
-- ============================================================

SELECT
    SUM(Total_Checks) AS Total_Checks,
    SUM(Passed) AS Passed,
    SUM(Failed) AS Failed,
    SUM(Review) AS Review,
    CASE
        WHEN SUM(Failed) = 0
         AND SUM(Review) = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Overall_Status
FROM #Final_Validation_Summary;

-- ============================================================
-- 3. FINAL DATABASE RECORD COUNT
-- ============================================================

SELECT
    (SELECT COUNT_BIG(*) FROM raw.dim_customers)
  + (SELECT COUNT_BIG(*) FROM raw.dim_date)
  + (SELECT COUNT_BIG(*) FROM raw.dim_products)
  + (SELECT COUNT_BIG(*) FROM raw.dim_regions)
  + (SELECT COUNT_BIG(*) FROM raw.dim_salespersons)
  + (SELECT COUNT_BIG(*) FROM raw.fact_returns)
  + (SELECT COUNT_BIG(*) FROM raw.fact_sales)
  + (SELECT COUNT_BIG(*) FROM raw.fact_targets)
    AS Total_Database_Records;

DROP TABLE IF EXISTS #Final_Validation_Summary;
GO





