

USE Business_Performance_Analytics;
GO

-- ============================================================
-- PROJECT: BUSINESS PERFORMANCE DIAGNOSIS
-- FILE: 04_Business_KPI_Analysis.sql
-- STEP 1: EXECUTIVE BUSINESS KPI BASELINE
-- ============================================================

WITH Sales_KPIs AS (
    SELECT
        COUNT_BIG(*) AS Total_Orders,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN 1 ELSE 0 END) AS Completed_Orders,

        SUM(CASE WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0 END) AS Cancelled_Orders,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Net_Revenue ELSE 0 END) AS Total_Revenue,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Gross_Profit ELSE 0 END) AS Total_Gross_Profit,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Operating_Profit ELSE 0 END) AS Total_Operating_Profit,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN COGS ELSE 0 END) AS Total_COGS,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Discount_Amount ELSE 0 END) AS Total_Discount,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Shipping_Cost ELSE 0 END) AS Total_Shipping_Cost

    FROM raw.fact_sales
)

SELECT
    Total_Orders,
    Completed_Orders,
    Cancelled_Orders,

    Total_Revenue,
    Total_Gross_Profit,
    Total_Operating_Profit,
    Total_COGS,
    Total_Discount,
    Total_Shipping_Cost,

    CAST(
        100.0 * Total_Gross_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(12,2)
    ) AS Gross_Margin_Pct,

    CAST(
        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(12,2)
    ) AS Operating_Margin_Pct,

    CAST(
        Total_Revenue
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value,

    CAST(
        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
        AS DECIMAL(12,2)
    ) AS Cancellation_Rate_Pct

FROM Sales_KPIs;
GO






USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 2: MONTHLY REVENUE AND PROFITABILITY TRENDS
-- ============================================================

WITH Monthly_Performance AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,

        COUNT_BIG(*) AS Completed_Orders,

        SUM(Net_Revenue) AS Monthly_Revenue,
        SUM(Gross_Profit) AS Monthly_Gross_Profit,
        SUM(Operating_Profit) AS Monthly_Operating_Profit,
        SUM(COGS) AS Monthly_COGS,
        SUM(Discount_Amount) AS Monthly_Discount

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
),

Monthly_Growth AS (
    SELECT
        *,
        LAG(Monthly_Revenue) OVER (
            ORDER BY Month_Start
        ) AS Previous_Month_Revenue,

        LAG(Monthly_Operating_Profit) OVER (
            ORDER BY Month_Start
        ) AS Previous_Month_Profit
    FROM Monthly_Performance
)

SELECT
    Month_Start,
    Completed_Orders,
    Monthly_Revenue,
    Monthly_Gross_Profit,
    Monthly_Operating_Profit,
    Monthly_COGS,
    Monthly_Discount,

    CAST(
        100.0 * Monthly_Gross_Profit
        / NULLIF(Monthly_Revenue, 0)
        AS DECIMAL(12,2)
    ) AS Gross_Margin_Pct,

    CAST(
        100.0 * Monthly_Operating_Profit
        / NULLIF(Monthly_Revenue, 0)
        AS DECIMAL(12,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * (
            Monthly_Revenue - Previous_Month_Revenue
        ) / NULLIF(Previous_Month_Revenue, 0)
        AS DECIMAL(12,2)
    ) AS Revenue_MoM_Growth_Pct,

    CAST(
        100.0 * (
            Monthly_Operating_Profit - Previous_Month_Profit
        ) / NULLIF(ABS(Previous_Month_Profit), 0)
        AS DECIMAL(12,2)
    ) AS Profit_MoM_Change_Pct

FROM Monthly_Growth
ORDER BY Month_Start;
GO






USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 2B: MONTHLY PERFORMANCE RECONCILIATION
-- ============================================================

WITH Monthly_Performance AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,
        COUNT_BIG(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Monthly_Revenue,
        SUM(Operating_Profit) AS Monthly_Operating_Profit
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
)
SELECT
    COUNT(*) AS Total_Months,
    MIN(Month_Start) AS First_Month,
    MAX(Month_Start) AS Last_Month,
    SUM(Completed_Orders) AS Total_Completed_Orders,
    SUM(Monthly_Revenue) AS Total_Revenue,
    SUM(Monthly_Operating_Profit) AS Total_Operating_Profit,

    CASE
        WHEN COUNT(*) = 45
         AND MIN(Month_Start) = '2023-01-01'
         AND MAX(Month_Start) = '2026-09-01'
         AND SUM(Completed_Orders) = 65554
         AND ABS(
             SUM(Monthly_Revenue) - 2048039191.72
         ) <= 0.05
         AND ABS(
             SUM(Monthly_Operating_Profit) - 496573515.04
         ) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status
FROM Monthly_Performance;
GO







USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 3A: ANNUAL BUSINESS PERFORMANCE
-- ============================================================

WITH Annual_Performance AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,

        COUNT_BIG(*) AS Completed_Orders,

        SUM(Net_Revenue) AS Annual_Revenue,
        SUM(Gross_Profit) AS Annual_Gross_Profit,
        SUM(Operating_Profit) AS Annual_Operating_Profit,
        SUM(COGS) AS Annual_COGS,
        SUM(Discount_Amount) AS Annual_Discount,
        SUM(Shipping_Cost) AS Annual_Shipping_Cost,

        COUNT(DISTINCT MONTH(Order_Date))
            AS Months_Available

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY YEAR(Order_Date)
)

SELECT
    Sales_Year,
    Months_Available,

    CASE
        WHEN Months_Available = 12 THEN 'Full Year'
        ELSE 'Partial Year'
    END AS Reporting_Period,

    Completed_Orders,
    Annual_Revenue,
    Annual_Gross_Profit,
    Annual_Operating_Profit,
    Annual_COGS,
    Annual_Discount,
    Annual_Shipping_Cost,

    CAST(
        100.0 * Annual_Gross_Profit
        / NULLIF(Annual_Revenue, 0)
        AS DECIMAL(12,2)
    ) AS Gross_Margin_Pct,

    CAST(
        100.0 * Annual_Operating_Profit
        / NULLIF(Annual_Revenue, 0)
        AS DECIMAL(12,2)
    ) AS Operating_Margin_Pct,

    CAST(
        Annual_Revenue
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value

FROM Annual_Performance
ORDER BY Sales_Year;
GO




USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 3B: COMPARABLE-PERIOD YOY PERFORMANCE
-- JANUARY TO SEPTEMBER FOR ALL YEARS
-- ============================================================

WITH Comparable_Annual_Performance AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,

        COUNT_BIG(*) AS Completed_Orders,

        SUM(Net_Revenue) AS Revenue,
        SUM(Gross_Profit) AS Gross_Profit,
        SUM(Operating_Profit) AS Operating_Profit,

        COUNT(DISTINCT MONTH(Order_Date))
            AS Months_Available

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
      AND MONTH(Order_Date) BETWEEN 1 AND 9
    GROUP BY YEAR(Order_Date)
),

Annual_Metrics AS (
    SELECT
        *,
        CAST(
            100.0 * Operating_Profit
            / NULLIF(Revenue, 0)
            AS DECIMAL(12,4)
        ) AS Operating_Margin_Pct
    FROM Comparable_Annual_Performance
),

YoY_Comparison AS (
    SELECT
        *,
        LAG(Revenue) OVER (
            ORDER BY Sales_Year
        ) AS Previous_Year_Revenue,

        LAG(Operating_Profit) OVER (
            ORDER BY Sales_Year
        ) AS Previous_Year_Profit,

        LAG(Completed_Orders) OVER (
            ORDER BY Sales_Year
        ) AS Previous_Year_Orders,

        LAG(Operating_Margin_Pct) OVER (
            ORDER BY Sales_Year
        ) AS Previous_Year_Margin

    FROM Annual_Metrics
)

SELECT
    Sales_Year,
    Months_Available,
    Completed_Orders,
    Revenue,
    Gross_Profit,
    Operating_Profit,

    CAST(
        Operating_Margin_Pct AS DECIMAL(12,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * (Revenue - Previous_Year_Revenue)
        / NULLIF(Previous_Year_Revenue, 0)
        AS DECIMAL(12,2)
    ) AS Revenue_YoY_Growth_Pct,

    CAST(
        100.0 * (Operating_Profit - Previous_Year_Profit)
        / NULLIF(ABS(Previous_Year_Profit), 0)
        AS DECIMAL(12,2)
    ) AS Profit_YoY_Change_Pct,

    CAST(
        100.0 * (Completed_Orders - Previous_Year_Orders)
        / NULLIF(Previous_Year_Orders, 0)
        AS DECIMAL(12,2)
    ) AS Orders_YoY_Growth_Pct,

    CAST(
        Operating_Margin_Pct - Previous_Year_Margin
        AS DECIMAL(12,2)
    ) AS Margin_Change_PP

FROM YoY_Comparison
ORDER BY Sales_Year;
GO






USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 3C: ANNUAL AND YOY RECONCILIATION
-- ============================================================

WITH Annual_Performance AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,
        COUNT_BIG(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Revenue,
        SUM(Operating_Profit) AS Operating_Profit,
        COUNT(DISTINCT MONTH(Order_Date)) AS Months_Available
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY YEAR(Order_Date)
),
Comparable_Performance AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,
        COUNT(DISTINCT MONTH(Order_Date)) AS Comparable_Months
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
      AND MONTH(Order_Date) BETWEEN 1 AND 9
    GROUP BY YEAR(Order_Date)
)
SELECT
    (SELECT COUNT(*) FROM Annual_Performance)
        AS Total_Years,

    (SELECT SUM(Completed_Orders) FROM Annual_Performance)
        AS Total_Completed_Orders,

    (SELECT SUM(Revenue) FROM Annual_Performance)
        AS Total_Revenue,

    (SELECT SUM(Operating_Profit) FROM Annual_Performance)
        AS Total_Operating_Profit,

    (SELECT COUNT(*) FROM Comparable_Performance
     WHERE Comparable_Months = 9)
        AS Years_With_Nine_Months,

    CASE
        WHEN (SELECT COUNT(*) FROM Annual_Performance) = 4
         AND (SELECT SUM(Completed_Orders)
              FROM Annual_Performance) = 65554
         AND ABS(
             (SELECT SUM(Revenue) FROM Annual_Performance)
             - 2048039191.72
         ) <= 0.05
         AND ABS(
             (SELECT SUM(Operating_Profit) FROM Annual_Performance)
             - 496573515.04
         ) <= 0.05
         AND (SELECT COUNT(*) FROM Comparable_Performance
              WHERE Comparable_Months = 9) = 4
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status;
GO


USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 4A: OVERALL REVENUE TARGET ACHIEVEMENT
-- ====================================================

WITH Monthly_Region_Sales AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,
        Region_ID,
        SUM(Net_Revenue) AS Actual_Revenue
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ),
        Region_ID
),

Target_Comparison AS (
    SELECT
        t.Month_Start,
        t.Region_ID,
        t.Revenue_Target,
        COALESCE(s.Actual_Revenue, 0) AS Actual_Revenue
    FROM raw.fact_targets t
    LEFT JOIN Monthly_Region_Sales s
        ON t.Month_Start = s.Month_Start
       AND t.Region_ID = s.Region_ID
)

SELECT
    SUM(Revenue_Target) AS Total_Revenue_Target,

    SUM(Actual_Revenue) AS Total_Actual_Revenue,

    SUM(Actual_Revenue)
        - SUM(Revenue_Target) AS Revenue_Variance,

    CAST(
        100.0 * SUM(Actual_Revenue)
        / NULLIF(SUM(Revenue_Target), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Achievement_Pct,

    CASE
        WHEN SUM(Actual_Revenue) >= SUM(Revenue_Target)
        THEN 'Target Achieved'
        ELSE 'Below Target'
    END AS Target_Status

FROM Target_Comparison;
GO






USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 4B: REGIONAL REVENUE TARGET PERFORMANCE
-- ====================================================

WITH Regional_Sales AS (
    SELECT
        Region_ID,
        SUM(Net_Revenue) AS Actual_Revenue
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY Region_ID
),

Regional_Targets AS (
    SELECT
        Region_ID,
        SUM(Revenue_Target) AS Revenue_Target
    FROM raw.fact_targets
    GROUP BY Region_ID
)

SELECT
    r.Region_ID,
    r.Region,
    r.State,
    r.City,

    t.Revenue_Target,
    COALESCE(s.Actual_Revenue, 0) AS Actual_Revenue,

    COALESCE(s.Actual_Revenue, 0)
        - t.Revenue_Target AS Revenue_Variance,

    CAST(
        100.0 * COALESCE(s.Actual_Revenue, 0)
        / NULLIF(t.Revenue_Target, 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Achievement_Pct,

    CASE
        WHEN COALESCE(s.Actual_Revenue, 0)
             >= t.Revenue_Target
        THEN 'Target Achieved'
        ELSE 'Below Target'
    END AS Target_Status

FROM Regional_Targets t

JOIN raw.dim_regions r
    ON t.Region_ID = r.Region_ID

LEFT JOIN Regional_Sales s
    ON t.Region_ID = s.Region_ID

ORDER BY Revenue_Variance ASC;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 4C: MONTHLY REVENUE TARGET ACHIEVEMENT
-- ====================================================

WITH Monthly_Sales AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,
        SUM(Net_Revenue) AS Actual_Revenue
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
),

Monthly_Targets AS (
    SELECT
        Month_Start,
        SUM(Revenue_Target) AS Revenue_Target
    FROM raw.fact_targets
    GROUP BY Month_Start
)

SELECT
    t.Month_Start,
    t.Revenue_Target,
    COALESCE(s.Actual_Revenue, 0) AS Actual_Revenue,

    COALESCE(s.Actual_Revenue, 0)
        - t.Revenue_Target AS Revenue_Variance,

    CAST(
        100.0 * COALESCE(s.Actual_Revenue, 0)
        / NULLIF(t.Revenue_Target, 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Achievement_Pct,

    CASE
        WHEN COALESCE(s.Actual_Revenue, 0)
             >= t.Revenue_Target
        THEN 'Target Achieved'
        ELSE 'Below Target'
    END AS Target_Status

FROM Monthly_Targets t
LEFT JOIN Monthly_Sales s
    ON t.Month_Start = s.Month_Start

ORDER BY t.Month_Start;
GO






USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 4D: REVENUE TARGET FINAL VALIDATION
-- ====================================================

WITH Monthly_Sales AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,
        SUM(Net_Revenue) AS Actual_Revenue
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
),

Monthly_Targets AS (
    SELECT
        Month_Start,
        SUM(Revenue_Target) AS Revenue_Target
    FROM raw.fact_targets
    GROUP BY Month_Start
),

Monthly_Comparison AS (
    SELECT
        t.Month_Start,
        t.Revenue_Target,
        COALESCE(s.Actual_Revenue, 0) AS Actual_Revenue
    FROM Monthly_Targets t
    LEFT JOIN Monthly_Sales s
        ON t.Month_Start = s.Month_Start
)

SELECT
    COUNT(*) AS Total_Months,

    SUM(CASE
        WHEN Actual_Revenue >= Revenue_Target
        THEN 1 ELSE 0
    END) AS Months_Target_Achieved,

    SUM(CASE
        WHEN Actual_Revenue < Revenue_Target
        THEN 1 ELSE 0
    END) AS Months_Below_Target,

    SUM(Revenue_Target) AS Total_Revenue_Target,
    SUM(Actual_Revenue) AS Total_Actual_Revenue,

    CASE
        WHEN COUNT(*) = 45
         AND ABS(SUM(Revenue_Target)
             - 2460969351.89) <= 0.05
         AND ABS(SUM(Actual_Revenue)
             - 2048039191.72) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Monthly_Comparison;
GO




USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 5A: OVERALL PROFIT TARGET ACHIEVEMENT
-- ====================================================

WITH Monthly_Region_Profit AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,

        Region_ID,

        SUM(Operating_Profit) AS Actual_Profit

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'

    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ),
        Region_ID
),

Profit_Comparison AS (
    SELECT
        t.Month_Start,
        t.Region_ID,
        t.Profit_Target,

        COALESCE(p.Actual_Profit, 0) AS Actual_Profit

    FROM raw.fact_targets t

    LEFT JOIN Monthly_Region_Profit p
        ON t.Month_Start = p.Month_Start
       AND t.Region_ID = p.Region_ID
)

SELECT
    SUM(Profit_Target) AS Total_Profit_Target,

    SUM(Actual_Profit) AS Total_Actual_Profit,

    SUM(Actual_Profit)
        - SUM(Profit_Target) AS Profit_Variance,

    CAST(
        100.0 * SUM(Actual_Profit)
        / NULLIF(SUM(Profit_Target), 0)
        AS DECIMAL(10,2)
    ) AS Profit_Achievement_Pct,

    CASE
        WHEN SUM(Actual_Profit) >= SUM(Profit_Target)
        THEN 'Target Achieved'
        ELSE 'Below Target'
    END AS Target_Status

FROM Profit_Comparison;
GO






USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 5B: REGIONAL PROFIT TARGET PERFORMANCE
-- ====================================================

WITH Regional_Profit AS (
    SELECT
        Region_ID,
        SUM(Operating_Profit) AS Actual_Profit
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY Region_ID
),

Regional_Targets AS (
    SELECT
        Region_ID,
        SUM(Profit_Target) AS Profit_Target
    FROM raw.fact_targets
    GROUP BY Region_ID
)

SELECT
    r.Region_ID,
    r.Region,
    r.State,
    r.City,

    t.Profit_Target,
    COALESCE(p.Actual_Profit, 0) AS Actual_Profit,

    COALESCE(p.Actual_Profit, 0)
        - t.Profit_Target AS Profit_Variance,

    CAST(
        100.0 * COALESCE(p.Actual_Profit, 0)
        / NULLIF(t.Profit_Target, 0)
        AS DECIMAL(10,2)
    ) AS Profit_Achievement_Pct,

    CASE
        WHEN COALESCE(p.Actual_Profit, 0)
             >= t.Profit_Target
        THEN 'Target Achieved'
        ELSE 'Below Target'
    END AS Target_Status

FROM Regional_Targets t

JOIN raw.dim_regions r
    ON t.Region_ID = r.Region_ID

LEFT JOIN Regional_Profit p
    ON t.Region_ID = p.Region_ID

ORDER BY Profit_Variance DESC;
GO






USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 5C: MONTHLY PROFIT TARGET ACHIEVEMENT
-- ====================================================

WITH Monthly_Profit AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,

        SUM(Operating_Profit) AS Actual_Profit

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'

    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
),

Monthly_Targets AS (
    SELECT
        Month_Start,
        SUM(Profit_Target) AS Profit_Target
    FROM raw.fact_targets
    GROUP BY Month_Start
)

SELECT
    t.Month_Start,
    t.Profit_Target,

    COALESCE(p.Actual_Profit, 0) AS Actual_Profit,

    COALESCE(p.Actual_Profit, 0)
        - t.Profit_Target AS Profit_Variance,

    CAST(
        100.0 * COALESCE(p.Actual_Profit, 0)
        / NULLIF(t.Profit_Target, 0)
        AS DECIMAL(10,2)
    ) AS Profit_Achievement_Pct,

    CASE
        WHEN COALESCE(p.Actual_Profit, 0)
             >= t.Profit_Target
        THEN 'Target Achieved'
        ELSE 'Below Target'
    END AS Target_Status

FROM Monthly_Targets t

LEFT JOIN Monthly_Profit p
    ON t.Month_Start = p.Month_Start

ORDER BY t.Month_Start;
GO









USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 5D: FINAL PROFIT TARGET VALIDATION
-- ====================================================

WITH Monthly_Profit AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,

        SUM(Operating_Profit) AS Actual_Profit

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'

    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
),

Monthly_Targets AS (
    SELECT
        Month_Start,
        SUM(Profit_Target) AS Profit_Target
    FROM raw.fact_targets
    GROUP BY Month_Start
),

Monthly_Comparison AS (
    SELECT
        t.Month_Start,
        t.Profit_Target,
        COALESCE(p.Actual_Profit, 0) AS Actual_Profit
    FROM Monthly_Targets t
    LEFT JOIN Monthly_Profit p
        ON t.Month_Start = p.Month_Start
)

SELECT
    COUNT(*) AS Total_Months,

    SUM(CASE
        WHEN Actual_Profit >= Profit_Target
        THEN 1 ELSE 0
    END) AS Months_Target_Achieved,

    SUM(CASE
        WHEN Actual_Profit < Profit_Target
        THEN 1 ELSE 0
    END) AS Months_Below_Target,

    SUM(Profit_Target) AS Total_Profit_Target,

    SUM(Actual_Profit) AS Total_Actual_Profit,

    SUM(Actual_Profit) - SUM(Profit_Target)
        AS Profit_Variance,

    CASE
        WHEN COUNT(*) = 45
         AND ABS(SUM(Profit_Target)
             - 494375414.78) <= 0.05
         AND ABS(SUM(Actual_Profit)
             - 496573515.04) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Monthly_Comparison;
GO




USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 6A: SALES CHANNEL PERFORMANCE
-- ====================================================

SELECT
    Sales_Channel,

    COUNT(*) AS Completed_Orders,

    SUM(Net_Revenue) AS Total_Revenue,

    SUM(Gross_Profit) AS Total_Gross_Profit,

    SUM(Operating_Profit) AS Total_Operating_Profit,

    SUM(Discount_Amount) AS Total_Discount,

    SUM(Shipping_Cost) AS Total_Shipping_Cost,

    CAST(
        SUM(Net_Revenue) * 1.0 / NULLIF(COUNT(*), 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value,

    CAST(
        100.0 * SUM(Operating_Profit)
        / NULLIF(SUM(Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * SUM(Net_Revenue)
        / NULLIF(
            (SELECT SUM(Net_Revenue)
             FROM raw.fact_sales
             WHERE Order_Status = 'Completed'),
            0
        )
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct

FROM raw.fact_sales

WHERE Order_Status = 'Completed'

GROUP BY Sales_Channel

ORDER BY Total_Revenue DESC;
GO





USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 6B: SALES CHANNEL CANCELLATION ANALYSIS
-- ====================================================

SELECT
    Sales_Channel,

    COUNT(*) AS Total_Orders,

    SUM(CASE
        WHEN Order_Status = 'Completed'
        THEN 1 ELSE 0
    END) AS Completed_Orders,

    SUM(CASE
        WHEN Order_Status = 'Cancelled'
        THEN 1 ELSE 0
    END) AS Cancelled_Orders,

    CAST(
        100.0 * SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Cancellation_Rate_Pct,

    SUM(CASE
        WHEN Order_Status = 'Cancelled'
        THEN Net_Revenue ELSE 0
    END) AS Cancelled_Order_Recorded_Revenue,

    SUM(CASE
        WHEN Order_Status = 'Completed'
        THEN Net_Revenue ELSE 0
    END) AS Completed_Revenue

FROM raw.fact_sales

GROUP BY Sales_Channel

ORDER BY Cancellation_Rate_Pct DESC;
GO






USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 6C: SALES CHANNEL FINAL VALIDATION
-- ====================================================

WITH Channel_Performance AS (
    SELECT
        Sales_Channel,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN 1 ELSE 0
        END) AS Completed_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN Net_Revenue ELSE 0
        END) AS Completed_Revenue,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN Operating_Profit ELSE 0
        END) AS Completed_Profit

    FROM raw.fact_sales
    GROUP BY Sales_Channel
)

SELECT
    COUNT(*) AS Total_Channels,

    SUM(Total_Orders) AS Total_Orders,

    SUM(Completed_Orders) AS Completed_Orders,

    SUM(Cancelled_Orders) AS Cancelled_Orders,

    SUM(Completed_Revenue) AS Total_Revenue,

    SUM(Completed_Profit) AS Total_Operating_Profit,

    CASE
        WHEN COUNT(*) = 4
         AND SUM(Total_Orders) = 75000
         AND SUM(Completed_Orders) = 65554
         AND SUM(Cancelled_Orders) = 9446
         AND ABS(
             SUM(Completed_Revenue) - 2048039191.72
         ) <= 0.05
         AND ABS(
             SUM(Completed_Profit) - 496573515.04
         ) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Channel_Performance;
GO



USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 7A: PRODUCT CATEGORY PERFORMANCE
-- ====================================================

SELECT
    p.Category,

    COUNT(*) AS Completed_Orders,

    SUM(s.Quantity) AS Units_Sold,

    SUM(s.Net_Revenue) AS Total_Revenue,

    SUM(s.COGS) AS Total_COGS,

    SUM(s.Gross_Profit) AS Total_Gross_Profit,

    SUM(s.Operating_Profit) AS Total_Operating_Profit,

    SUM(s.Discount_Amount) AS Total_Discount,

    CAST(
        100.0 * SUM(s.Gross_Profit)
        / NULLIF(SUM(s.Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Gross_Margin_Pct,

    CAST(
        100.0 * SUM(s.Operating_Profit)
        / NULLIF(SUM(s.Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * SUM(s.Net_Revenue)
        / NULLIF(
            (SELECT SUM(Net_Revenue)
             FROM raw.fact_sales
             WHERE Order_Status = 'Completed'),
            0
        )
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct

FROM raw.fact_sales s

INNER JOIN raw.dim_products p
    ON s.Product_ID = p.Product_ID

WHERE s.Order_Status = 'Completed'

GROUP BY p.Category

ORDER BY Total_Revenue DESC;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 7B: PRODUCT SUBCATEGORY PERFORMANCE
-- ====================================================

SELECT
    p.Category,
    p.Subcategory,

    COUNT(*) AS Completed_Orders,

    SUM(s.Quantity) AS Units_Sold,

    SUM(s.Net_Revenue) AS Total_Revenue,

    SUM(s.Gross_Profit) AS Total_Gross_Profit,

    SUM(s.Operating_Profit) AS Total_Operating_Profit,

    SUM(s.Discount_Amount) AS Total_Discount,

    CAST(
        SUM(s.Net_Revenue) * 1.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value,

    CAST(
        100.0 * SUM(s.Operating_Profit)
        / NULLIF(SUM(s.Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct

FROM raw.fact_sales s

INNER JOIN raw.dim_products p
    ON s.Product_ID = p.Product_ID

WHERE s.Order_Status = 'Completed'

GROUP BY
    p.Category,
    p.Subcategory

ORDER BY Total_Revenue DESC;
GO




USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 7C: PRODUCT SUBCATEGORY RANKING
-- ====================================================

WITH Subcategory_Performance AS (
    SELECT
        p.Category,
        p.Subcategory,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Profit,

        CAST(
            100.0 * SUM(s.Operating_Profit)
            / NULLIF(SUM(s.Net_Revenue), 0)
            AS DECIMAL(10,2)
        ) AS Operating_Margin_Pct

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        p.Category,
        p.Subcategory
)

SELECT
    Category,
    Subcategory,
    Completed_Orders,
    Total_Revenue,
    Total_Profit,
    Operating_Margin_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Revenue DESC
    ) AS Revenue_Rank,

    DENSE_RANK() OVER (
        ORDER BY Operating_Margin_Pct DESC
    ) AS Margin_Rank,

    DENSE_RANK() OVER (
        PARTITION BY Category
        ORDER BY Total_Revenue DESC
    ) AS Rank_Within_Category

FROM Subcategory_Performance

ORDER BY Revenue_Rank;
GO




USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 7D: PRODUCT PERFORMANCE FINAL VALIDATION
-- ====================================================

WITH Product_Performance AS (
    SELECT
        p.Category,
        p.Subcategory,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        p.Category,
        p.Subcategory
)

SELECT
    COUNT(DISTINCT Category) AS Total_Categories,

    COUNT(*) AS Total_Subcategories,

    SUM(Completed_Orders) AS Total_Completed_Orders,

    SUM(Total_Revenue) AS Total_Revenue,

    SUM(Total_Profit) AS Total_Operating_Profit,

    CASE
        WHEN COUNT(DISTINCT Category) = 4
         AND COUNT(*) = 16
         AND SUM(Completed_Orders) = 65554
         AND ABS(
             SUM(Total_Revenue) - 2048039191.72
         ) <= 0.05
         AND ABS(
             SUM(Total_Profit) - 496573515.04
         ) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Product_Performance;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 8A: DISCOUNT BAND PERFORMANCE ANALYSIS
-- ====================================================

WITH Discount_Data AS (
    SELECT
        Order_ID,
        Net_Revenue,
        Gross_Sales,
        Discount_Amount,
        Operating_Profit,

        CASE
            WHEN Gross_Sales > 0
            THEN 100.0 * Discount_Amount / Gross_Sales
            ELSE 0
        END AS Effective_Discount_Pct

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
),

Discount_Bands AS (
    SELECT
        *,
        CASE
            WHEN Effective_Discount_Pct = 0
                THEN 'No Discount'
            WHEN Effective_Discount_Pct < 5
                THEN 'Low Discount'
            WHEN Effective_Discount_Pct < 10
                THEN 'Moderate Discount'
            WHEN Effective_Discount_Pct < 15
                THEN 'High Discount'
            ELSE 'Very High Discount'
        END AS Discount_Category

    FROM Discount_Data
)

SELECT
    Discount_Category,

    COUNT(*) AS Completed_Orders,

    SUM(Net_Revenue) AS Total_Revenue,

    SUM(Discount_Amount) AS Total_Discount,

    SUM(Operating_Profit) AS Total_Operating_Profit,

    CAST(
        AVG(Effective_Discount_Pct)
        AS DECIMAL(10,2)
    ) AS Average_Discount_Pct,

    CAST(
        100.0 * SUM(Operating_Profit)
        / NULLIF(SUM(Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * SUM(Net_Revenue)
        / NULLIF(
            (SELECT SUM(Net_Revenue)
             FROM raw.fact_sales
             WHERE Order_Status = 'Completed'),
            0
        )
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct

FROM Discount_Bands

GROUP BY Discount_Category

ORDER BY Average_Discount_Pct;
GO






USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 8B: DISCOUNT IMPACT BY PRODUCT CATEGORY
-- ====================================================

WITH Category_Discounts AS (
    SELECT
        p.Category,
        s.Order_ID,
        s.Gross_Sales,
        s.Net_Revenue,
        s.Discount_Amount,
        s.Operating_Profit,

        CASE
            WHEN s.Gross_Sales > 0
            THEN 100.0 * s.Discount_Amount / s.Gross_Sales
            ELSE 0
        END AS Effective_Discount_Pct

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
)

SELECT
    Category,

    COUNT(*) AS Completed_Orders,

    SUM(Net_Revenue) AS Total_Revenue,

    SUM(Discount_Amount) AS Total_Discount,

    SUM(Operating_Profit) AS Total_Operating_Profit,

    CAST(
        AVG(Effective_Discount_Pct)
        AS DECIMAL(10,2)
    ) AS Average_Discount_Pct,

    CAST(
        100.0 * SUM(Discount_Amount)
        / NULLIF(SUM(Gross_Sales), 0)
        AS DECIMAL(10,2)
    ) AS Weighted_Discount_Pct,

    SUM(
        CASE
            WHEN Effective_Discount_Pct >= 15
            THEN 1 ELSE 0
        END
    ) AS Very_High_Discount_Orders,

    CAST(
        100.0 * SUM(
            CASE
                WHEN Effective_Discount_Pct >= 15
                THEN 1 ELSE 0
            END
        ) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Very_High_Discount_Order_Pct,

    CAST(
        100.0 * SUM(Operating_Profit)
        / NULLIF(SUM(Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct

FROM Category_Discounts

GROUP BY Category

ORDER BY Weighted_Discount_Pct DESC;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 8C: DISCOUNT VS LOSS-MAKING ORDERS
-- ====================================================

WITH Discount_Data AS (
    SELECT
        Order_ID,
        Net_Revenue,
        Operating_Profit,

        CASE
            WHEN Gross_Sales > 0
            THEN 100.0 * Discount_Amount / Gross_Sales
            ELSE 0
        END AS Effective_Discount_Pct

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
),

Discount_Bands AS (
    SELECT
        *,
        CASE
            WHEN Effective_Discount_Pct = 0
                THEN 'No Discount'
            WHEN Effective_Discount_Pct < 5
                THEN 'Low Discount'
            WHEN Effective_Discount_Pct < 10
                THEN 'Moderate Discount'
            WHEN Effective_Discount_Pct < 15
                THEN 'High Discount'
            ELSE 'Very High Discount'
        END AS Discount_Category

    FROM Discount_Data
)

SELECT
    Discount_Category,

    COUNT(*) AS Completed_Orders,

    SUM(CASE
        WHEN Operating_Profit < 0
        THEN 1 ELSE 0
    END) AS Loss_Making_Orders,

    CAST(
        100.0 * SUM(CASE
            WHEN Operating_Profit < 0
            THEN 1 ELSE 0
        END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Loss_Making_Order_Pct,

    SUM(CASE
        WHEN Operating_Profit < 0
        THEN Operating_Profit ELSE 0
    END) AS Total_Operating_Loss,

    CAST(
        100.0 * SUM(Operating_Profit)
        / NULLIF(SUM(Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct

FROM Discount_Bands

GROUP BY Discount_Category

ORDER BY Loss_Making_Order_Pct DESC;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 8D: DISCOUNT ANALYSIS FINAL VALIDATION
-- ====================================================

WITH Discount_Bands AS (
    SELECT
        Order_ID,
        Net_Revenue,
        Discount_Amount,
        Operating_Profit,

        CASE
            WHEN Discount_Amount = 0
                THEN 'No Discount'
            WHEN 100.0 * Discount_Amount
                 / NULLIF(Gross_Sales, 0) < 5
                THEN 'Low Discount'
            WHEN 100.0 * Discount_Amount
                 / NULLIF(Gross_Sales, 0) < 10
                THEN 'Moderate Discount'
            WHEN 100.0 * Discount_Amount
                 / NULLIF(Gross_Sales, 0) < 15
                THEN 'High Discount'
            ELSE 'Very High Discount'
        END AS Discount_Category

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
)

SELECT
    COUNT(DISTINCT Discount_Category)
        AS Total_Discount_Bands,

    COUNT(*) AS Completed_Orders,

    SUM(Net_Revenue) AS Total_Revenue,

    SUM(Discount_Amount) AS Total_Discount,

    SUM(Operating_Profit) AS Total_Operating_Profit,

    SUM(CASE
        WHEN Operating_Profit < 0
        THEN 1 ELSE 0
    END) AS Loss_Making_Orders,

    CASE
        WHEN COUNT(DISTINCT Discount_Category) = 5
         AND COUNT(*) = 65554
         AND ABS(SUM(Net_Revenue)
             - 2048039191.72) <= 0.05
         AND ABS(SUM(Operating_Profit)
             - 496573515.04) <= 0.05
         AND SUM(CASE
             WHEN Operating_Profit < 0
             THEN 1 ELSE 0
         END) = 989
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Discount_Bands;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 9A: CUSTOMER SEGMENT PERFORMANCE
-- ====================================================

WITH Segment_Performance AS (
    SELECT
        c.Segment,

        COUNT(DISTINCT s.Customer_ID) AS Active_Customers,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Gross_Profit) AS Total_Gross_Profit,

        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_customers c
        ON s.Customer_ID = c.Customer_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY c.Segment
)

SELECT
    Segment,
    Active_Customers,
    Completed_Orders,
    Total_Revenue,
    Total_Gross_Profit,
    Total_Operating_Profit,
    Total_Discount,

    CAST(
        Total_Revenue * 1.0
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value,

    CAST(
        Total_Revenue * 1.0
        / NULLIF(Active_Customers, 0)
        AS DECIMAL(18,2)
    ) AS Revenue_Per_Active_Customer,

    CAST(
        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * Total_Revenue
        / NULLIF(SUM(Total_Revenue) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Revenue DESC
    ) AS Revenue_Rank

FROM Segment_Performance

ORDER BY Revenue_Rank;
GO








USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 9B: CUSTOMER INDUSTRY PERFORMANCE
-- ====================================================

WITH Industry_Performance AS (
    SELECT
        c.Industry,

        COUNT(DISTINCT s.Customer_ID) AS Active_Customers,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_customers c
        ON s.Customer_ID = c.Customer_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY c.Industry
)

SELECT
    Industry,
    Active_Customers,
    Completed_Orders,
    Total_Revenue,
    Total_Operating_Profit,
    Total_Discount,

    CAST(
        Total_Revenue * 1.0
        / NULLIF(Active_Customers, 0)
        AS DECIMAL(18,2)
    ) AS Revenue_Per_Customer,

    CAST(
        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * Total_Revenue
        / NULLIF(SUM(Total_Revenue) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Revenue DESC
    ) AS Revenue_Rank

FROM Industry_Performance

ORDER BY Revenue_Rank;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 9C: CUSTOMER REVENUE CONCENTRATION
-- ====================================================

WITH Customer_Revenue AS (
    SELECT
        c.Customer_ID,
        c.Customer_Name,
        c.Segment,
        c.Industry,

        COUNT(*) AS Completed_Orders,
        SUM(s.Net_Revenue) AS Total_Revenue,
        SUM(s.Operating_Profit) AS Total_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_customers c
        ON s.Customer_ID = c.Customer_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        c.Customer_ID,
        c.Customer_Name,
        c.Segment,
        c.Industry
),

Customer_Ranking AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, Customer_ID
        ) AS Customer_Rank,

        DENSE_RANK() OVER (
            ORDER BY Total_Revenue DESC
        ) AS Revenue_Rank,

        SUM(Total_Revenue) OVER ()
            AS Company_Revenue

    FROM Customer_Revenue
)

SELECT TOP 20
    Customer_Rank,
    Customer_ID,
    Customer_Name,
    Segment,
    Industry,
    Completed_Orders,
    Total_Revenue,
    Total_Profit,

    CAST(
        100.0 * Total_Revenue
        / NULLIF(Company_Revenue, 0)
        AS DECIMAL(10,3)
    ) AS Revenue_Contribution_Pct,

    CAST(
        100.0 * Total_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct

FROM Customer_Ranking

ORDER BY Customer_Rank;
GO









USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 9D: CUSTOMER REVENUE CONCENTRATION
-- ====================================================

WITH Customer_Revenue AS (
    SELECT
        Customer_ID,
        SUM(Net_Revenue) AS Total_Revenue

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'

    GROUP BY Customer_ID
),

Customer_Ranking AS (
    SELECT
        Customer_ID,
        Total_Revenue,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, Customer_ID
        ) AS Customer_Rank,

        COUNT(*) OVER () AS Total_Customers

    FROM Customer_Revenue
)

SELECT
    COUNT(*) AS Active_Customers,

    SUM(Total_Revenue) AS Company_Revenue,

    CAST(
        100.0 * SUM(
            CASE
                WHEN Customer_Rank <=
                     CEILING(Total_Customers * 0.10)
                THEN Total_Revenue ELSE 0
            END
        ) / NULLIF(SUM(Total_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Top_10_Pct_Revenue_Share,

    CAST(
        100.0 * SUM(
            CASE
                WHEN Customer_Rank <=
                     CEILING(Total_Customers * 0.20)
                THEN Total_Revenue ELSE 0
            END
        ) / NULLIF(SUM(Total_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Top_20_Pct_Revenue_Share,

    CAST(
        100.0 * SUM(
            CASE
                WHEN Customer_Rank <=
                     CEILING(Total_Customers * 0.50)
                THEN Total_Revenue ELSE 0
            END
        ) / NULLIF(SUM(Total_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Top_50_Pct_Revenue_Share

FROM Customer_Ranking;
GO








USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 9E: FINAL CUSTOMER ANALYSIS VALIDATION
-- ====================================================

WITH Customer_Performance AS (
    SELECT
        c.Customer_ID,
        c.Segment,
        c.Industry,
        COUNT(*) AS Completed_Orders,
        SUM(s.Net_Revenue) AS Total_Revenue,
        SUM(s.Operating_Profit) AS Total_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_customers c
        ON s.Customer_ID = c.Customer_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        c.Customer_ID,
        c.Segment,
        c.Industry
)

SELECT
    COUNT(*) AS Active_Customers,

    COUNT(DISTINCT Segment) AS Customer_Segments,

    COUNT(DISTINCT Industry) AS Customer_Industries,

    SUM(Completed_Orders) AS Completed_Orders,

    SUM(Total_Revenue) AS Total_Revenue,

    SUM(Total_Profit) AS Total_Operating_Profit,

    CASE
        WHEN COUNT(*) = 4000
         AND COUNT(DISTINCT Segment) = 3
         AND COUNT(DISTINCT Industry) = 7
         AND SUM(Completed_Orders) = 65554
         AND ABS(SUM(Total_Revenue)
             - 2048039191.72) <= 0.05
         AND ABS(SUM(Total_Profit)
             - 496573515.04) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Customer_Performance;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 10A: REGIONAL REVENUE AND PROFITABILITY
-- ====================================================

WITH Regional_Performance AS (
    SELECT
        r.Region_ID,
        r.Region,
        r.State,
        r.City,

        COUNT(*) AS Completed_Orders,

        COUNT(DISTINCT s.Customer_ID) AS Active_Customers,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Gross_Profit) AS Total_Gross_Profit,

        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_regions r
        ON s.Region_ID = r.Region_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        r.Region_ID,
        r.Region,
        r.State,
        r.City
)

SELECT
    Region_ID,
    Region,
    State,
    City,
    Completed_Orders,
    Active_Customers,
    Total_Revenue,
    Total_Gross_Profit,
    Total_Operating_Profit,
    Total_Discount,

    CAST(
        Total_Revenue * 1.0
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value,

    CAST(
        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * Total_Revenue
        / NULLIF(SUM(Total_Revenue) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Revenue DESC
    ) AS Revenue_Rank,

    DENSE_RANK() OVER (
        ORDER BY Total_Operating_Profit DESC
    ) AS Profit_Rank

FROM Regional_Performance

ORDER BY Revenue_Rank;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 10B: GEOGRAPHIC REGION PERFORMANCE
-- ====================================================

WITH Geographic_Performance AS (
    SELECT
        r.Region,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Gross_Profit) AS Total_Gross_Profit,

        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_regions r
        ON s.Region_ID = r.Region_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY r.Region
)

SELECT
    Region,
    Completed_Orders,
    Total_Revenue,
    Total_Gross_Profit,
    Total_Operating_Profit,
    Total_Discount,

    CAST(
        Total_Revenue * 1.0
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value,

    CAST(
        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * Total_Revenue
        / NULLIF(SUM(Total_Revenue) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Revenue DESC
    ) AS Revenue_Rank,

    DENSE_RANK() OVER (
        ORDER BY Total_Operating_Profit DESC
    ) AS Profit_Rank

FROM Geographic_Performance

ORDER BY Revenue_Rank;
GO








USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 10C: REGIONAL YEAR-OVER-YEAR PERFORMANCE
-- Comparable Period: Jan-Sep 2025 vs Jan-Sep 2026
-- ====================================================

WITH Regional_Yearly_Performance AS (
    SELECT
        r.Region,

        YEAR(s.Order_Date) AS Sales_Year,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Operating_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_regions r
        ON s.Region_ID = r.Region_ID

    WHERE s.Order_Status = 'Completed'
      AND s.Order_Date >= '2025-01-01'
      AND s.Order_Date < '2026-10-01'
      AND MONTH(s.Order_Date) <= 9

    GROUP BY
        r.Region,
        YEAR(s.Order_Date)
),

Regional_Comparison AS (
    SELECT
        Region,

        SUM(CASE WHEN Sales_Year = 2025
            THEN Total_Revenue ELSE 0 END
        ) AS Revenue_2025,

        SUM(CASE WHEN Sales_Year = 2026
            THEN Total_Revenue ELSE 0 END
        ) AS Revenue_2026,

        SUM(CASE WHEN Sales_Year = 2025
            THEN Total_Operating_Profit ELSE 0 END
        ) AS Profit_2025,

        SUM(CASE WHEN Sales_Year = 2026
            THEN Total_Operating_Profit ELSE 0 END
        ) AS Profit_2026,

        SUM(CASE WHEN Sales_Year = 2025
            THEN Completed_Orders ELSE 0 END
        ) AS Orders_2025,

        SUM(CASE WHEN Sales_Year = 2026
            THEN Completed_Orders ELSE 0 END
        ) AS Orders_2026

    FROM Regional_Yearly_Performance

    GROUP BY Region
)

SELECT
    Region,

    Revenue_2025,
    Revenue_2026,

    CAST(
        100.0 * (Revenue_2026 - Revenue_2025)
        / NULLIF(Revenue_2025, 0)
        AS DECIMAL(10,2)
    ) AS Revenue_YoY_Growth_Pct,

    Profit_2025,
    Profit_2026,

    CAST(
        100.0 * (Profit_2026 - Profit_2025)
        / NULLIF(Profit_2025, 0)
        AS DECIMAL(10,2)
    ) AS Profit_YoY_Growth_Pct,

    Orders_2025,
    Orders_2026,

    CAST(
        100.0 * (Orders_2026 - Orders_2025)
        / NULLIF(Orders_2025, 0)
        AS DECIMAL(10,2)
    ) AS Orders_YoY_Growth_Pct,

    CASE
        WHEN Revenue_2026 > Revenue_2025
            THEN 'Revenue Growth'
        WHEN Revenue_2026 < Revenue_2025
            THEN 'Revenue Decline'
        ELSE 'No Change'
    END AS Revenue_Trend

FROM Regional_Comparison

ORDER BY Revenue_YoY_Growth_Pct DESC;
GO








USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 10D: REGIONAL OPERATING MARGIN COMPARISON
-- Jan-Sep 2025 vs Jan-Sep 2026
-- ====================================================

WITH Regional_Financials AS (
    SELECT
        r.Region,

        SUM(CASE
            WHEN s.Order_Date >= '2025-01-01'
             AND s.Order_Date < '2025-10-01'
            THEN s.Net_Revenue ELSE 0
        END) AS Revenue_2025,

        SUM(CASE
            WHEN s.Order_Date >= '2025-01-01'
             AND s.Order_Date < '2025-10-01'
            THEN s.Operating_Profit ELSE 0
        END) AS Profit_2025,

        SUM(CASE
            WHEN s.Order_Date >= '2026-01-01'
             AND s.Order_Date < '2026-10-01'
            THEN s.Net_Revenue ELSE 0
        END) AS Revenue_2026,

        SUM(CASE
            WHEN s.Order_Date >= '2026-01-01'
             AND s.Order_Date < '2026-10-01'
            THEN s.Operating_Profit ELSE 0
        END) AS Profit_2026

    FROM raw.fact_sales s

    INNER JOIN raw.dim_regions r
        ON s.Region_ID = r.Region_ID

    WHERE s.Order_Status = 'Completed'
      AND s.Order_Date >= '2025-01-01'
      AND s.Order_Date < '2026-10-01'

    GROUP BY r.Region
),

Margin_Comparison AS (
    SELECT
        Region,

        CAST(
            100.0 * Profit_2025
            / NULLIF(Revenue_2025, 0)
            AS DECIMAL(10,2)
        ) AS Margin_2025_Pct,

        CAST(
            100.0 * Profit_2026
            / NULLIF(Revenue_2026, 0)
            AS DECIMAL(10,2)
        ) AS Margin_2026_Pct

    FROM Regional_Financials
)

SELECT
    Region,
    Margin_2025_Pct,
    Margin_2026_Pct,

    CAST(
        Margin_2026_Pct - Margin_2025_Pct
        AS DECIMAL(10,2)
    ) AS Margin_Change_PP,

    CASE
        WHEN Margin_2026_Pct < Margin_2025_Pct
            THEN 'Margin Decline'
        WHEN Margin_2026_Pct > Margin_2025_Pct
            THEN 'Margin Improvement'
        ELSE 'No Change'
    END AS Margin_Trend

FROM Margin_Comparison

ORDER BY Margin_Change_PP;
GO








USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 10E: FINAL REGIONAL PERFORMANCE VALIDATION
-- ====================================================

WITH Regional_Performance AS (
    SELECT
        r.Region_ID,
        r.Region,
        r.City,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Operating_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_regions r
        ON s.Region_ID = r.Region_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        r.Region_ID,
        r.Region,
        r.City
)

SELECT
    COUNT(*) AS Total_Business_Locations,

    COUNT(DISTINCT Region) AS Geographic_Regions,

    SUM(Completed_Orders) AS Completed_Orders,

    SUM(Total_Revenue) AS Total_Revenue,

    SUM(Total_Operating_Profit) AS Total_Operating_Profit,

    CASE
        WHEN COUNT(*) = 12
         AND COUNT(DISTINCT Region) = 5
         AND SUM(Completed_Orders) = 65554
         AND ABS(
             SUM(Total_Revenue) - 2048039191.72
         ) <= 0.05
         AND ABS(
             SUM(Total_Operating_Profit) - 496573515.04
         ) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Regional_Performance;
GO








USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 11A: SALESPERSON PERFORMANCE RANKING
-- ====================================================

WITH Salesperson_Performance AS (
    SELECT
        sp.Salesperson_ID,
        sp.Salesperson_Name,
        sp.Team,
        sp.Experience_Years,
        r.Region,
        r.City,

        COUNT(*) AS Completed_Orders,

        COUNT(DISTINCT s.Customer_ID) AS Active_Customers,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_salespersons sp
        ON s.Salesperson_ID = sp.Salesperson_ID

    INNER JOIN raw.dim_regions r
        ON sp.Region_ID = r.Region_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        sp.Salesperson_ID,
        sp.Salesperson_Name,
        sp.Team,
        sp.Experience_Years,
        r.Region,
        r.City
),

Ranked_Salespersons AS (
    SELECT
        *,

        CAST(
            Total_Revenue * 1.0
            / NULLIF(Completed_Orders, 0)
            AS DECIMAL(18,2)
        ) AS Average_Order_Value,

        CAST(
            100.0 * Total_Operating_Profit
            / NULLIF(Total_Revenue, 0)
            AS DECIMAL(10,2)
        ) AS Operating_Margin_Pct,

        DENSE_RANK() OVER (
            ORDER BY Total_Revenue DESC
        ) AS Revenue_Rank,

        DENSE_RANK() OVER (
            ORDER BY Total_Operating_Profit DESC
        ) AS Profit_Rank,

        ROW_NUMBER() OVER (
            PARTITION BY Team
            ORDER BY Total_Revenue DESC, Salesperson_ID
        ) AS Rank_Within_Team

    FROM Salesperson_Performance
)

SELECT TOP 20
    Salesperson_ID,
    Salesperson_Name,
    Team,
    Experience_Years,
    Region,
    City,
    Completed_Orders,
    Active_Customers,
    Total_Revenue,
    Total_Operating_Profit,
    Total_Discount,
    Average_Order_Value,
    Operating_Margin_Pct,
    Revenue_Rank,
    Profit_Rank,
    Rank_Within_Team

FROM Ranked_Salespersons

ORDER BY Revenue_Rank;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 11B: SALES TEAM PERFORMANCE ANALYSIS
-- ====================================================

WITH Team_Performance AS (
    SELECT
        sp.Team,

        COUNT(DISTINCT sp.Salesperson_ID)
            AS Active_Salespersons,

        COUNT(*) AS Completed_Orders,

        COUNT(DISTINCT s.Customer_ID)
            AS Active_Customers,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Gross_Profit) AS Total_Gross_Profit,

        SUM(s.Operating_Profit)
            AS Total_Operating_Profit,

        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_salespersons sp
        ON s.Salesperson_ID = sp.Salesperson_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY sp.Team
)

SELECT
    Team,
    Active_Salespersons,
    Completed_Orders,
    Active_Customers,
    Total_Revenue,
    Total_Gross_Profit,
    Total_Operating_Profit,
    Total_Discount,

    CAST(
        Total_Revenue * 1.0
        / NULLIF(Active_Salespersons, 0)
        AS DECIMAL(18,2)
    ) AS Revenue_Per_Salesperson,

    CAST(
        Total_Revenue * 1.0
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value,

    CAST(
        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * Total_Revenue
        / NULLIF(SUM(Total_Revenue) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Revenue DESC
    ) AS Revenue_Rank,

    DENSE_RANK() OVER (
        ORDER BY Total_Operating_Profit DESC
    ) AS Profit_Rank

FROM Team_Performance

ORDER BY Revenue_Rank;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 11C: EXPERIENCE VS SALES PERFORMANCE
-- ====================================================

WITH Salesperson_Performance AS (
    SELECT
        sp.Salesperson_ID,
        sp.Experience_Years,

        CASE
            WHEN sp.Experience_Years <= 2 THEN '0-2 Years'
            WHEN sp.Experience_Years <= 5 THEN '3-5 Years'
            WHEN sp.Experience_Years <= 8 THEN '6-8 Years'
            ELSE '9+ Years'
        END AS Experience_Band,

        COUNT(*) AS Completed_Orders,
        SUM(s.Net_Revenue) AS Total_Revenue,
        SUM(s.Operating_Profit) AS Total_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_salespersons sp
        ON s.Salesperson_ID = sp.Salesperson_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        sp.Salesperson_ID,
        sp.Experience_Years
)

SELECT
    Experience_Band,

    COUNT(*) AS Active_Salespersons,

    SUM(Completed_Orders) AS Completed_Orders,

    SUM(Total_Revenue) AS Total_Revenue,

    SUM(Total_Profit) AS Total_Operating_Profit,

    CAST(
        SUM(Total_Revenue) * 1.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(18,2)
    ) AS Revenue_Per_Salesperson,

    CAST(
        SUM(Total_Revenue) * 1.0
        / NULLIF(SUM(Completed_Orders), 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value,

    CAST(
        100.0 * SUM(Total_Profit)
        / NULLIF(SUM(Total_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct

FROM Salesperson_Performance

GROUP BY Experience_Band

ORDER BY
    CASE Experience_Band
        WHEN '0-2 Years' THEN 1
        WHEN '3-5 Years' THEN 2
        WHEN '6-8 Years' THEN 3
        ELSE 4
    END;
GO









USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 11D: SALESPERSON LOSS-MAKING ORDER ANALYSIS
-- ====================================================

WITH Salesperson_Profitability AS (
    SELECT
        sp.Salesperson_ID,
        sp.Salesperson_Name,
        sp.Team,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Profit,

        SUM(CASE
            WHEN s.Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0
            THEN s.Operating_Profit
            ELSE 0
        END) AS Total_Operating_Loss,

        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_salespersons sp
        ON s.Salesperson_ID = sp.Salesperson_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        sp.Salesperson_ID,
        sp.Salesperson_Name,
        sp.Team
)

SELECT TOP 20
    Salesperson_ID,
    Salesperson_Name,
    Team,
    Completed_Orders,
    Loss_Making_Orders,

    CAST(
        100.0 * Loss_Making_Orders
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Loss_Making_Order_Pct,

    Total_Operating_Loss,
    Total_Revenue,
    Total_Profit,
    Total_Discount,

    CAST(
        100.0 * Total_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    DENSE_RANK() OVER (
        ORDER BY Loss_Making_Orders DESC
    ) AS Loss_Order_Rank

FROM Salesperson_Profitability

ORDER BY
    Loss_Making_Orders DESC,
    Total_Operating_Loss ASC,
    Salesperson_ID;
GO




USE Business_Performance_Analytics;
GO





-- ====================================================
-- STEP 11E: FINAL SALESPERSON PERFORMANCE VALIDATION
-- ====================================================

WITH Salesperson_Performance AS (
    SELECT
        sp.Salesperson_ID,
        sp.Team,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(CASE
            WHEN s.Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders

    FROM raw.fact_sales s

    INNER JOIN raw.dim_salespersons sp
        ON s.Salesperson_ID = sp.Salesperson_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        sp.Salesperson_ID,
        sp.Team
)

SELECT
    COUNT(*) AS Active_Salespersons,

    COUNT(DISTINCT Team) AS Sales_Teams,

    SUM(Completed_Orders) AS Completed_Orders,

    SUM(Total_Revenue) AS Total_Revenue,

    SUM(Total_Operating_Profit) AS Total_Operating_Profit,

    SUM(Loss_Making_Orders) AS Loss_Making_Orders,

    CASE
        WHEN COUNT(*) = 96
         AND COUNT(DISTINCT Team) = 3
         AND SUM(Completed_Orders) = 65554
         AND SUM(Loss_Making_Orders) = 989
         AND ABS(
             SUM(Total_Revenue) - 2048039191.72
         ) <= 0.05
         AND ABS(
             SUM(Total_Operating_Profit) - 496573515.04
         ) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Salesperson_Performance;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 12A: OVERALL RETURNS AND REFUNDS ANALYSIS
-- Reporting Cutoff: October 14, 2026
-- =====================================================

DECLARE @Report_Date DATE = '2026-10-14';

WITH Completed_Sales AS (
    SELECT
        Order_ID,
        Net_Revenue,
        Operating_Profit
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
),

Valid_Returns AS (
    SELECT
        r.Order_ID,
        r.Refund_Amount
    FROM raw.fact_returns r
    WHERE r.Return_Date <= @Report_Date
),

Return_Analysis AS (
    SELECT
        s.Order_ID,
        s.Net_Revenue,
        s.Operating_Profit,
        r.Refund_Amount,

        CASE
            WHEN r.Order_ID IS NOT NULL THEN 1
            ELSE 0
        END AS Is_Returned

    FROM Completed_Sales s
    LEFT JOIN Valid_Returns r
        ON s.Order_ID = r.Order_ID
)

SELECT
    COUNT(*) AS Completed_Orders,

    SUM(Is_Returned) AS Returned_Orders,

    COUNT(*) - SUM(Is_Returned) AS Non_Returned_Orders,

    CAST(
        100.0 * SUM(Is_Returned)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Return_Rate_Pct,

    SUM(Net_Revenue) AS Completed_Revenue,

    SUM(COALESCE(Refund_Amount, 0))
        AS Completed_Order_Refunds,

    CAST(
        100.0 * SUM(COALESCE(Refund_Amount, 0))
        / NULLIF(SUM(Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Refund_To_Revenue_Pct,

    SUM(Net_Revenue)
        - SUM(COALESCE(Refund_Amount, 0))
        AS Revenue_After_Refunds

FROM Return_Analysis;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 12B: RETURN REASONS AND REFUND IMPACT
-- Reporting Cutoff: October 14, 2026
-- Completed Orders Only
-- ====================================================

DECLARE @Report_Date DATE = '2026-10-14';

WITH Return_Reason_Performance AS (
    SELECT
        r.Return_Reason,

        COUNT(*) AS Returned_Orders,

        SUM(r.Refund_Amount) AS Total_Refund,

        SUM(s.Net_Revenue) AS Returned_Order_Revenue

    FROM raw.fact_returns r

    INNER JOIN raw.fact_sales s
        ON r.Order_ID = s.Order_ID

    WHERE s.Order_Status = 'Completed'
      AND r.Return_Date <= @Report_Date

    GROUP BY r.Return_Reason
)

SELECT
    Return_Reason,
    Returned_Orders,
    Total_Refund,

    CAST(
        Total_Refund * 1.0
        / NULLIF(Returned_Orders, 0)
        AS DECIMAL(18,2)
    ) AS Average_Refund,

    CAST(
        100.0 * Returned_Orders
        / NULLIF(SUM(Returned_Orders) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Return_Share_Pct,

    CAST(
        100.0 * Total_Refund
        / NULLIF(SUM(Total_Refund) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Refund_Share_Pct,

    CAST(
        100.0 * Total_Refund
        / NULLIF(Returned_Order_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Refund_To_Returned_Revenue_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Refund DESC
    ) AS Refund_Impact_Rank

FROM Return_Reason_Performance

ORDER BY Refund_Impact_Rank;
GO








USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 12C: CATEGORY RETURN RATE AND REFUND IMPACT
-- Completed Orders Only
-- Reporting Cutoff: October 14, 2026
-- ====================================================

DECLARE @Report_Date DATE = '2026-10-14';

WITH Category_Returns AS (
    SELECT
        p.Category,
        s.Order_ID,
        s.Net_Revenue,
        s.Operating_Profit,
        r.Refund_Amount,

        CASE
            WHEN r.Return_ID IS NOT NULL THEN 1
            ELSE 0
        END AS Is_Returned

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    LEFT JOIN raw.fact_returns r
        ON s.Order_ID = r.Order_ID
       AND r.Return_Date <= @Report_Date

    WHERE s.Order_Status = 'Completed'
),

Category_Performance AS (
    SELECT
        Category,

        COUNT(*) AS Completed_Orders,

        SUM(Is_Returned) AS Returned_Orders,

        SUM(Net_Revenue) AS Total_Revenue,

        SUM(Operating_Profit) AS Total_Operating_Profit,

        SUM(COALESCE(Refund_Amount, 0))
            AS Total_Refund

    FROM Category_Returns

    GROUP BY Category
)

SELECT
    Category,
    Completed_Orders,
    Returned_Orders,

    CAST(
        100.0 * Returned_Orders
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Return_Rate_Pct,

    Total_Revenue,
    Total_Refund,

    CAST(
        100.0 * Total_Refund
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Refund_To_Revenue_Pct,

    Total_Operating_Profit,

    DENSE_RANK() OVER (
        ORDER BY Total_Refund DESC
    ) AS Refund_Impact_Rank

FROM Category_Performance

ORDER BY Refund_Impact_Rank;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 12D: SUBCATEGORY RETURN AND REFUND ANALYSIS
-- Completed Orders Only
-- Reporting Cutoff: October 14, 2026
-- ====================================================

DECLARE @Report_Date DATE = '2026-10-14';

WITH Subcategory_Returns AS (
    SELECT
        p.Category,
        p.Subcategory,
        s.Order_ID,
        s.Net_Revenue,
        r.Refund_Amount,

        CASE
            WHEN r.Return_ID IS NOT NULL THEN 1
            ELSE 0
        END AS Is_Returned

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    LEFT JOIN raw.fact_returns r
        ON s.Order_ID = r.Order_ID
       AND r.Return_Date <= @Report_Date

    WHERE s.Order_Status = 'Completed'
),

Subcategory_Performance AS (
    SELECT
        Category,
        Subcategory,

        COUNT(*) AS Completed_Orders,

        SUM(Is_Returned) AS Returned_Orders,

        SUM(Net_Revenue) AS Total_Revenue,

        SUM(COALESCE(Refund_Amount, 0))
            AS Total_Refund

    FROM Subcategory_Returns

    GROUP BY Category, Subcategory
)

SELECT
    Category,
    Subcategory,
    Completed_Orders,
    Returned_Orders,

    CAST(
        100.0 * Returned_Orders
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Return_Rate_Pct,

    Total_Revenue,
    Total_Refund,

    CAST(
        100.0 * Total_Refund
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Refund_To_Revenue_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Refund DESC
    ) AS Refund_Impact_Rank,

    DENSE_RANK() OVER (
        ORDER BY
            100.0 * Returned_Orders
            / NULLIF(Completed_Orders, 0) DESC
    ) AS Return_Rate_Rank

FROM Subcategory_Performance

ORDER BY Refund_Impact_Rank;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 12E: RETURN REASONS BY PRODUCT CATEGORY
-- Completed Orders Only
-- Reporting Cutoff: October 14, 2026
-- ====================================================

DECLARE @Report_Date DATE = '2026-10-14';

WITH Category_Return_Reasons AS (
    SELECT
        p.Category,
        r.Return_Reason,

        COUNT(*) AS Returned_Orders,

        SUM(r.Refund_Amount) AS Total_Refund

    FROM raw.fact_returns r

    INNER JOIN raw.fact_sales s
        ON r.Order_ID = s.Order_ID

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
      AND r.Return_Date <= @Report_Date

    GROUP BY
        p.Category,
        r.Return_Reason
),

Ranked_Reasons AS (
    SELECT
        Category,
        Return_Reason,
        Returned_Orders,
        Total_Refund,

        CAST(
            100.0 * Returned_Orders
            / NULLIF(
                SUM(Returned_Orders) OVER (
                    PARTITION BY Category
                ), 0
            )
            AS DECIMAL(10,2)
        ) AS Category_Return_Share_Pct,

        CAST(
            100.0 * Total_Refund
            / NULLIF(
                SUM(Total_Refund) OVER (
                    PARTITION BY Category
                ), 0
            )
            AS DECIMAL(10,2)
        ) AS Category_Refund_Share_Pct,

        ROW_NUMBER() OVER (
            PARTITION BY Category
            ORDER BY Total_Refund DESC, Return_Reason
        ) AS Reason_Rank

    FROM Category_Return_Reasons
)

SELECT
    Category,
    Return_Reason,
    Returned_Orders,
    Total_Refund,
    Category_Return_Share_Pct,
    Category_Refund_Share_Pct,
    Reason_Rank

FROM Ranked_Reasons

ORDER BY
    Category,
    Reason_Rank;
GO









USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 12F: MONTHLY RETURN RATE AND REFUND TREND
-- Grouped by original order month
-- Reporting Cutoff: October 14, 2026
-- ====================================================

DECLARE @Report_Date DATE = '2026-10-14';

WITH Monthly_Returns AS (
    SELECT
        DATEFROMPARTS(
            YEAR(s.Order_Date),
            MONTH(s.Order_Date),
            1
        ) AS Order_Month,

        COUNT(*) AS Completed_Orders,

        SUM(CASE
            WHEN r.Return_ID IS NOT NULL THEN 1
            ELSE 0
        END) AS Returned_Orders,

        SUM(s.Net_Revenue) AS Completed_Revenue,

        SUM(COALESCE(r.Refund_Amount, 0))
            AS Total_Refund

    FROM raw.fact_sales s

    LEFT JOIN raw.fact_returns r
        ON s.Order_ID = r.Order_ID
       AND r.Return_Date <= @Report_Date

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        DATEFROMPARTS(
            YEAR(s.Order_Date),
            MONTH(s.Order_Date),
            1
        )
),

Monthly_KPIs AS (
    SELECT
        Order_Month,
        Completed_Orders,
        Returned_Orders,
        Completed_Revenue,
        Total_Refund,

        CAST(
            100.0 * Returned_Orders
            / NULLIF(Completed_Orders, 0)
            AS DECIMAL(10,2)
        ) AS Return_Rate_Pct,

        CAST(
            100.0 * Total_Refund
            / NULLIF(Completed_Revenue, 0)
            AS DECIMAL(10,2)
        ) AS Refund_To_Revenue_Pct

    FROM Monthly_Returns
)

SELECT
    Order_Month,
    Completed_Orders,
    Returned_Orders,
    Return_Rate_Pct,
    Total_Refund,
    Refund_To_Revenue_Pct,

    CAST(
        Return_Rate_Pct -
        LAG(Return_Rate_Pct) OVER (
            ORDER BY Order_Month
        )
        AS DECIMAL(10,2)
    ) AS Return_Rate_MoM_Change_PP

FROM Monthly_KPIs

ORDER BY Order_Month;
GO







USE Business_Performance_Analytics;
GO

DECLARE @Report_Date DATE = '2026-10-14';

WITH Monthly_Returns AS (
    SELECT
        DATEFROMPARTS(
            YEAR(s.Order_Date),
            MONTH(s.Order_Date),
            1
        ) AS Order_Month,

        COUNT(*) AS Completed_Orders,

        SUM(CASE
            WHEN r.Return_ID IS NOT NULL THEN 1
            ELSE 0
        END) AS Returned_Orders,

        SUM(s.Net_Revenue) AS Completed_Revenue,

        SUM(COALESCE(r.Refund_Amount, 0)) AS Total_Refund

    FROM raw.fact_sales s

    LEFT JOIN raw.fact_returns r
        ON s.Order_ID = r.Order_ID
       AND r.Return_Date <= @Report_Date

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        DATEFROMPARTS(
            YEAR(s.Order_Date),
            MONTH(s.Order_Date),
            1
        )
)

SELECT
    COUNT(*) AS Total_Months,
    SUM(Completed_Orders) AS Completed_Orders,
    SUM(Returned_Orders) AS Returned_Orders,
    SUM(Completed_Revenue) AS Total_Revenue,
    SUM(Total_Refund) AS Total_Refund,

    CASE
        WHEN COUNT(*) = 45
         AND SUM(Completed_Orders) = 65554
         AND SUM(Returned_Orders) = 2744
         AND ABS(SUM(Completed_Revenue) - 2048039191.72) <= 0.05
         AND ABS(SUM(Total_Refund) - 79409325.81) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Monthly_Returns;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 12G: REGIONAL RETURNS AND REFUND ANALYSIS
-- Completed Orders Only
-- Reporting Cutoff: October 14, 2026
-- ====================================================

DECLARE @Report_Date DATE = '2026-10-14';

WITH Regional_Returns AS (
    SELECT
        rg.Region_ID,
        rg.Region,
        rg.State,
        rg.City,

        s.Order_ID,
        s.Net_Revenue,
        s.Operating_Profit,

        CASE
            WHEN r.Return_ID IS NOT NULL THEN 1
            ELSE 0
        END AS Is_Returned,

        COALESCE(r.Refund_Amount, 0) AS Refund_Amount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_regions rg
        ON s.Region_ID = rg.Region_ID

    LEFT JOIN raw.fact_returns r
        ON s.Order_ID = r.Order_ID
       AND r.Return_Date <= @Report_Date

    WHERE s.Order_Status = 'Completed'
),

Regional_Performance AS (
    SELECT
        Region_ID,
        Region,
        State,
        City,

        COUNT(*) AS Completed_Orders,

        SUM(Is_Returned) AS Returned_Orders,

        SUM(Net_Revenue) AS Total_Revenue,

        SUM(Operating_Profit) AS Total_Operating_Profit,

        SUM(Refund_Amount) AS Total_Refund

    FROM Regional_Returns

    GROUP BY
        Region_ID,
        Region,
        State,
        City
)

SELECT
    Region_ID,
    Region,
    State,
    City,

    Completed_Orders,
    Returned_Orders,

    CAST(
        100.0 * Returned_Orders
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Return_Rate_Pct,

    Total_Revenue,
    Total_Refund,

    CAST(
        100.0 * Total_Refund
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Refund_To_Revenue_Pct,

    Total_Operating_Profit,

    DENSE_RANK() OVER (
        ORDER BY Total_Refund DESC
    ) AS Refund_Impact_Rank,

    DENSE_RANK() OVER (
        ORDER BY
            100.0 * Returned_Orders
            / NULLIF(Completed_Orders, 0) DESC
    ) AS Return_Rate_Rank

FROM Regional_Performance

ORDER BY Refund_Impact_Rank;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 12H: FINAL RETURNS AND REFUNDS VALIDATION
-- Reporting Cutoff: October 14, 2026
-- ====================================================

DECLARE @Report_Date DATE = '2026-10-14';

WITH Completed_Order_Returns AS (
    SELECT
        s.Order_ID,
        s.Region_ID,
        s.Net_Revenue,

        CASE
            WHEN r.Return_ID IS NOT NULL THEN 1
            ELSE 0
        END AS Is_Returned,

        COALESCE(r.Refund_Amount, 0) AS Refund_Amount

    FROM raw.fact_sales s

    LEFT JOIN raw.fact_returns r
        ON s.Order_ID = r.Order_ID
       AND r.Return_Date <= @Report_Date

    WHERE s.Order_Status = 'Completed'
),

Validation_Totals AS (
    SELECT
        COUNT(*) AS Completed_Orders,
        SUM(Is_Returned) AS Returned_Orders,
        COUNT(DISTINCT Region_ID) AS Business_Locations,
        SUM(Net_Revenue) AS Total_Revenue,
        SUM(Refund_Amount) AS Total_Refund
    FROM Completed_Order_Returns
)

SELECT
    Completed_Orders,
    Returned_Orders,
    Business_Locations,
    Total_Revenue,
    Total_Refund,

    CAST(
        100.0 * Returned_Orders
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Return_Rate_Pct,

    CAST(
        100.0 * Total_Refund
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Refund_To_Revenue_Pct,

    CASE
        WHEN Completed_Orders = 65554
         AND Returned_Orders = 2744
         AND Business_Locations = 12
         AND ABS(Total_Revenue - 2048039191.72) <= 0.05
         AND ABS(Total_Refund - 79409325.81) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Validation_Totals;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 13A: ANNUAL PROFITABILITY AND MARGIN TREND
-- Compare Jan-Sep across all years
-- ====================================================

WITH Annual_Performance AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,

        COUNT(*) AS Completed_Orders,

        SUM(Net_Revenue) AS Total_Revenue,
        SUM(Gross_Profit) AS Total_Gross_Profit,
        SUM(Operating_Profit) AS Total_Operating_Profit,
        SUM(COGS) AS Total_COGS,
        SUM(Shipping_Cost) AS Total_Shipping_Cost,
        SUM(Discount_Amount) AS Total_Discount

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
      AND MONTH(Order_Date) <= 9

    GROUP BY YEAR(Order_Date)
),

Profitability_KPIs AS (
    SELECT
        *,

        CAST(
            100.0 * Total_Gross_Profit
            / NULLIF(Total_Revenue, 0)
            AS DECIMAL(10,2)
        ) AS Gross_Margin_Pct,

        CAST(
            100.0 * Total_Operating_Profit
            / NULLIF(Total_Revenue, 0)
            AS DECIMAL(10,2)
        ) AS Operating_Margin_Pct,

        CAST(
            100.0 * Total_COGS
            / NULLIF(Total_Revenue, 0)
            AS DECIMAL(10,2)
        ) AS COGS_Ratio_Pct,

        CAST(
            100.0 * Total_Discount
            / NULLIF(Total_Revenue + Total_Discount, 0)
            AS DECIMAL(10,2)
        ) AS Discount_Ratio_Pct

    FROM Annual_Performance
)

SELECT
    Sales_Year,
    Completed_Orders,
    Total_Revenue,
    Total_Gross_Profit,
    Total_Operating_Profit,

    Gross_Margin_Pct,
    Operating_Margin_Pct,
    COGS_Ratio_Pct,
    Discount_Ratio_Pct,

    CAST(
        Operating_Margin_Pct
        - LAG(Operating_Margin_Pct) OVER (
            ORDER BY Sales_Year
        )
        AS DECIMAL(10,2)
    ) AS Margin_YoY_Change_PP,

    CAST(
        100.0 * (
            Total_Operating_Profit
            - LAG(Total_Operating_Profit) OVER (
                ORDER BY Sales_Year
            )
        )
        / NULLIF(
            LAG(Total_Operating_Profit) OVER (
                ORDER BY Sales_Year
            ), 0
        )
        AS DECIMAL(10,2)
    ) AS Profit_YoY_Change_Pct

FROM Profitability_KPIs

ORDER BY Sales_Year;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 13B: OPERATING MARGIN BRIDGE (2024 VS 2026)
-- January-September comparison
-- =====================================================

WITH Annual_Margins AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,

        SUM(Net_Revenue) AS Revenue,
        SUM(Gross_Profit) AS Gross_Profit,
        SUM(Shipping_Cost) AS Shipping_Cost,
        SUM(Operating_Profit) AS Operating_Profit

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
      AND MONTH(Order_Date) <= 9
      AND YEAR(Order_Date) IN (2024, 2026)

    GROUP BY YEAR(Order_Date)
),

Margin_Ratios AS (
    SELECT
        Sales_Year,

        100.0 * Gross_Profit
            / NULLIF(Revenue, 0)
            AS Gross_Margin_Pct,

        100.0 * Shipping_Cost
            / NULLIF(Revenue, 0)
            AS Shipping_Ratio_Pct,

        100.0 * Operating_Profit
            / NULLIF(Revenue, 0)
            AS Operating_Margin_Pct

    FROM Annual_Margins
)

SELECT
    CAST(a.Operating_Margin_Pct AS DECIMAL(10,2))
        AS Operating_Margin_2024_Pct,

    CAST(b.Operating_Margin_Pct AS DECIMAL(10,2))
        AS Operating_Margin_2026_Pct,

    CAST(
        b.Operating_Margin_Pct
        - a.Operating_Margin_Pct
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Change_PP,

    CAST(
        b.Gross_Margin_Pct
        - a.Gross_Margin_Pct
        AS DECIMAL(10,2)
    ) AS Gross_Margin_Impact_PP,

    CAST(
        a.Shipping_Ratio_Pct
        - b.Shipping_Ratio_Pct
        AS DECIMAL(10,2)
    ) AS Shipping_Cost_Impact_PP,

    CAST(
        (b.Gross_Margin_Pct - a.Gross_Margin_Pct)
        + (a.Shipping_Ratio_Pct - b.Shipping_Ratio_Pct)
        AS DECIMAL(10,2)
    ) AS Explained_Margin_Change_PP

FROM Margin_Ratios a

CROSS JOIN Margin_Ratios b

WHERE a.Sales_Year = 2024
  AND b.Sales_Year = 2026;
GO







USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 13C: DISCOUNT AND COST PRESSURE ANALYSIS
-- 2024 VS 2026 | JANUARY-SEPTEMBER
-- ====================================================

WITH Annual_Financials AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,

        SUM(Gross_Sales) AS Gross_Sales,
        SUM(Discount_Amount) AS Total_Discount,
        SUM(Net_Revenue) AS Net_Revenue,
        SUM(COGS) AS Total_COGS,
        SUM(Gross_Profit) AS Gross_Profit,
        SUM(Shipping_Cost) AS Shipping_Cost,
        SUM(Operating_Profit) AS Operating_Profit

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
      AND YEAR(Order_Date) IN (2024, 2026)
      AND MONTH(Order_Date) BETWEEN 1 AND 9

    GROUP BY YEAR(Order_Date)
),

Financial_Ratios AS (
    SELECT
        Sales_Year,

        100.0 * Total_Discount
            / NULLIF(Gross_Sales, 0)
            AS Discount_Rate_Pct,

        100.0 * Total_COGS
            / NULLIF(Net_Revenue, 0)
            AS COGS_Ratio_Pct,

        100.0 * Gross_Profit
            / NULLIF(Net_Revenue, 0)
            AS Gross_Margin_Pct,

        100.0 * Shipping_Cost
            / NULLIF(Net_Revenue, 0)
            AS Shipping_Ratio_Pct,

        100.0 * Operating_Profit
            / NULLIF(Net_Revenue, 0)
            AS Operating_Margin_Pct

    FROM Annual_Financials
)

SELECT
    CAST(a.Discount_Rate_Pct AS DECIMAL(10,2))
        AS Discount_2024_Pct,

    CAST(b.Discount_Rate_Pct AS DECIMAL(10,2))
        AS Discount_2026_Pct,

    CAST(
        b.Discount_Rate_Pct - a.Discount_Rate_Pct
        AS DECIMAL(10,2)
    ) AS Discount_Change_PP,

    CAST(a.COGS_Ratio_Pct AS DECIMAL(10,2))
        AS COGS_2024_Pct,

    CAST(b.COGS_Ratio_Pct AS DECIMAL(10,2))
        AS COGS_2026_Pct,

    CAST(
        b.COGS_Ratio_Pct - a.COGS_Ratio_Pct
        AS DECIMAL(10,2)
    ) AS COGS_Change_PP,

    CAST(
        b.Gross_Margin_Pct - a.Gross_Margin_Pct
        AS DECIMAL(10,2)
    ) AS Gross_Margin_Change_PP,

    CAST(
        b.Operating_Margin_Pct - a.Operating_Margin_Pct
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Change_PP

FROM Financial_Ratios a

CROSS JOIN Financial_Ratios b

WHERE a.Sales_Year = 2024
  AND b.Sales_Year = 2026;
GO







USE Business_Performance_Analytics;
GO

-- ===================================================
-- STEP 13D: CATEGORY PROFITABILITY DETERIORATION
-- JAN-SEP 2024 VS JAN-SEP 2026
-- ===================================================

WITH Category_Yearly AS (
    SELECT
        p.Category,
        YEAR(s.Order_Date) AS Sales_Year,

        COUNT(*) AS Completed_Orders,
        SUM(s.Net_Revenue) AS Revenue,
        SUM(s.Operating_Profit) AS Operating_Profit,
        SUM(s.Discount_Amount) AS Total_Discount,
        SUM(s.Gross_Sales) AS Gross_Sales

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
      AND YEAR(s.Order_Date) IN (2024, 2026)
      AND MONTH(s.Order_Date) <= 9

    GROUP BY
        p.Category,
        YEAR(s.Order_Date)
),

Category_Margins AS (
    SELECT
        Category,
        Sales_Year,
        Revenue,
        Operating_Profit,

        100.0 * Operating_Profit
            / NULLIF(Revenue, 0)
            AS Operating_Margin_Pct,

        100.0 * Total_Discount
            / NULLIF(Gross_Sales, 0)
            AS Discount_Rate_Pct

    FROM Category_Yearly
),

Category_Comparison AS (
    SELECT
        Category,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Revenue END) AS Revenue_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Revenue END) AS Revenue_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Operating_Margin_Pct END)
            AS Margin_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Operating_Margin_Pct END)
            AS Margin_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Discount_Rate_Pct END)
            AS Discount_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Discount_Rate_Pct END)
            AS Discount_2026

    FROM Category_Margins

    GROUP BY Category
)

SELECT
    Category,
    Revenue_2024,
    Revenue_2026,

    CAST(Margin_2024 AS DECIMAL(10,2))
        AS Margin_2024_Pct,

    CAST(Margin_2026 AS DECIMAL(10,2))
        AS Margin_2026_Pct,

    CAST(
        Margin_2026 - Margin_2024
        AS DECIMAL(10,2)
    ) AS Margin_Change_PP,

    CAST(Discount_2024 AS DECIMAL(10,2))
        AS Discount_2024_Pct,

    CAST(Discount_2026 AS DECIMAL(10,2))
        AS Discount_2026_Pct,

    CAST(
        Discount_2026 - Discount_2024
        AS DECIMAL(10,2)
    ) AS Discount_Change_PP,

    DENSE_RANK() OVER (
        ORDER BY Margin_2026 - Margin_2024 ASC
    ) AS Margin_Deterioration_Rank

FROM Category_Comparison

ORDER BY Margin_Deterioration_Rank;
GO





USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 13E: CATEGORY COST STRUCTURE ANALYSIS
-- JAN-SEP 2024 VS JAN-SEP 2026
-- ====================================================

WITH Category_Financials AS (
    SELECT
        p.Category,
        YEAR(s.Order_Date) AS Sales_Year,

        SUM(s.Net_Revenue) AS Revenue,
        SUM(s.COGS) AS Total_COGS,
        SUM(s.Shipping_Cost) AS Shipping_Cost,
        SUM(s.Gross_Profit) AS Gross_Profit,
        SUM(s.Operating_Profit) AS Operating_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
      AND YEAR(s.Order_Date) IN (2024, 2026)
      AND MONTH(s.Order_Date) BETWEEN 1 AND 9

    GROUP BY
        p.Category,
        YEAR(s.Order_Date)
),

Cost_Ratios AS (
    SELECT
        Category,
        Sales_Year,

        100.0 * Total_COGS
            / NULLIF(Revenue, 0) AS COGS_Ratio,

        100.0 * Shipping_Cost
            / NULLIF(Revenue, 0) AS Shipping_Ratio,

        100.0 * Operating_Profit
            / NULLIF(Revenue, 0) AS Operating_Margin

    FROM Category_Financials
),

Category_Comparison AS (
    SELECT
        Category,

        MAX(CASE WHEN Sales_Year = 2024
            THEN COGS_Ratio END) AS COGS_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN COGS_Ratio END) AS COGS_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Shipping_Ratio END) AS Shipping_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Shipping_Ratio END) AS Shipping_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Operating_Margin END) AS Margin_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Operating_Margin END) AS Margin_2026

    FROM Cost_Ratios

    GROUP BY Category
)

SELECT
    Category,

    CAST(COGS_2024 AS DECIMAL(10,2))
        AS COGS_2024_Pct,

    CAST(COGS_2026 AS DECIMAL(10,2))
        AS COGS_2026_Pct,

    CAST(COGS_2026 - COGS_2024 AS DECIMAL(10,2))
        AS COGS_Change_PP,

    CAST(Shipping_2026 - Shipping_2024 AS DECIMAL(10,2))
        AS Shipping_Change_PP,

    CAST(Margin_2026 - Margin_2024 AS DECIMAL(10,2))
        AS Margin_Change_PP,

    DENSE_RANK() OVER (
        ORDER BY COGS_2026 - COGS_2024 DESC
    ) AS Cost_Pressure_Rank

FROM Category_Comparison

ORDER BY Cost_Pressure_Rank;
GO




USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 13F: SUBCATEGORY PROFITABILITY DETERIORATION
-- JAN-SEP 2024 VS JAN-SEP 2026
-- =====================================================

WITH Subcategory_Yearly AS (
    SELECT
        p.Category,
        p.Subcategory,
        YEAR(s.Order_Date) AS Sales_Year,

        COUNT(*) AS Completed_Orders,
        SUM(s.Net_Revenue) AS Revenue,
        SUM(s.COGS) AS Total_COGS,
        SUM(s.Operating_Profit) AS Operating_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
      AND YEAR(s.Order_Date) IN (2024, 2026)
      AND MONTH(s.Order_Date) BETWEEN 1 AND 9

    GROUP BY
        p.Category,
        p.Subcategory,
        YEAR(s.Order_Date)
),

Subcategory_KPIs AS (
    SELECT
        Category,
        Subcategory,
        Sales_Year,
        Revenue,
        Operating_Profit,

        100.0 * Operating_Profit
            / NULLIF(Revenue, 0) AS Operating_Margin,

        100.0 * Total_COGS
            / NULLIF(Revenue, 0) AS COGS_Ratio

    FROM Subcategory_Yearly
),

Subcategory_Comparison AS (
    SELECT
        Category,
        Subcategory,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Revenue END) AS Revenue_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Revenue END) AS Revenue_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Operating_Margin END) AS Margin_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Operating_Margin END) AS Margin_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN COGS_Ratio END) AS COGS_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN COGS_Ratio END) AS COGS_2026

    FROM Subcategory_KPIs

    GROUP BY
        Category,
        Subcategory
)

SELECT
    Category,
    Subcategory,
    Revenue_2024,
    Revenue_2026,

    CAST(Margin_2024 AS DECIMAL(10,2))
        AS Margin_2024_Pct,

    CAST(Margin_2026 AS DECIMAL(10,2))
        AS Margin_2026_Pct,

    CAST(
        Margin_2026 - Margin_2024
        AS DECIMAL(10,2)
    ) AS Margin_Change_PP,

    CAST(
        COGS_2026 - COGS_2024
        AS DECIMAL(10,2)
    ) AS COGS_Change_PP,

    DENSE_RANK() OVER (
        ORDER BY Margin_2026 - Margin_2024 ASC
    ) AS Deterioration_Rank,

    DENSE_RANK() OVER (
        PARTITION BY Category
        ORDER BY Margin_2026 - Margin_2024 ASC
    ) AS Rank_Within_Category

FROM Subcategory_Comparison

ORDER BY Deterioration_Rank;
GO






USE Business_Performance_Analytics;
GO

-- ====================================================
-- STEP 13G: LOSS-MAKING ORDERS BY PRODUCT CATEGORY
-- COMPLETED ORDERS ONLY
-- ====================================================

WITH Category_Losses AS (
    SELECT
        p.Category,

        COUNT(*) AS Completed_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0
            THEN s.Operating_Profit
            ELSE 0
        END) AS Total_Operating_Loss,

        SUM(s.Net_Revenue) AS Total_Revenue,

        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY p.Category
)

SELECT
    Category,
    Completed_Orders,
    Loss_Making_Orders,

    CAST(
        100.0 * Loss_Making_Orders
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Loss_Making_Order_Pct,

    Total_Operating_Loss,
    Total_Revenue,
    Total_Operating_Profit,
    Total_Discount,

    CAST(
        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * Loss_Making_Orders
        / NULLIF(
            SUM(Loss_Making_Orders) OVER (), 0
        )
        AS DECIMAL(10,2)
    ) AS Share_Of_Loss_Orders_Pct,

    DENSE_RANK() OVER (
        ORDER BY Loss_Making_Orders DESC
    ) AS Loss_Exposure_Rank

FROM Category_Losses

ORDER BY Loss_Exposure_Rank;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 13H: LOSS-MAKING ORDERS BY SUBCATEGORY
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Subcategory_Losses AS (
    SELECT
        p.Category,
        p.Subcategory,

        COUNT(*) AS Completed_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0
            THEN s.Operating_Profit
            ELSE 0
        END) AS Total_Operating_Loss,

        SUM(s.Net_Revenue) AS Total_Revenue,
        SUM(s.Operating_Profit) AS Total_Operating_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        p.Category,
        p.Subcategory
),

Loss_KPIs AS (
    SELECT
        *,

        CAST(
            100.0 * Loss_Making_Orders
            / NULLIF(Completed_Orders, 0)
            AS DECIMAL(10,2)
        ) AS Loss_Making_Order_Pct,

        CAST(
            100.0 * Total_Operating_Profit
            / NULLIF(Total_Revenue, 0)
            AS DECIMAL(10,2)
        ) AS Operating_Margin_Pct,

        CAST(
            100.0 * ABS(Total_Operating_Loss)
            / NULLIF(
                SUM(ABS(Total_Operating_Loss)) OVER (), 0
            )
            AS DECIMAL(10,2)
        ) AS Company_Loss_Share_Pct

    FROM Subcategory_Losses
)

SELECT
    Category,
    Subcategory,
    Completed_Orders,
    Loss_Making_Orders,
    Loss_Making_Order_Pct,
    Total_Operating_Loss,
    Total_Revenue,
    Total_Operating_Profit,
    Operating_Margin_Pct,
    Company_Loss_Share_Pct,

    DENSE_RANK() OVER (
        ORDER BY Total_Operating_Loss ASC
    ) AS Financial_Loss_Rank,

    DENSE_RANK() OVER (
        PARTITION BY Category
        ORDER BY Total_Operating_Loss ASC
    ) AS Rank_Within_Category

FROM Loss_KPIs

ORDER BY Financial_Loss_Rank;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 13I: LOSS-MAKING ORDER RECONCILIATION
-- =====================================================

WITH Category_Losses AS (
    SELECT
        p.Category,

        SUM(CASE
            WHEN s.Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0
            THEN s.Operating_Profit
            ELSE 0
        END) AS Operating_Loss

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY p.Category
),

Subcategory_Losses AS (
    SELECT
        p.Category,
        p.Subcategory,

        SUM(CASE
            WHEN s.Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0
            THEN s.Operating_Profit
            ELSE 0
        END) AS Operating_Loss

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        p.Category,
        p.Subcategory
),

Reconciliation AS (
    SELECT
        c.Category,
        c.Loss_Orders AS Category_Loss_Orders,
        SUM(sc.Loss_Orders) AS Subcategory_Loss_Orders,
        c.Operating_Loss AS Category_Operating_Loss,
        SUM(sc.Operating_Loss) AS Subcategory_Operating_Loss

    FROM Category_Losses c

    INNER JOIN Subcategory_Losses sc
        ON c.Category = sc.Category

    GROUP BY
        c.Category,
        c.Loss_Orders,
        c.Operating_Loss
)

SELECT
    Category,
    Category_Loss_Orders,
    Subcategory_Loss_Orders,
    Category_Operating_Loss,
    Subcategory_Operating_Loss,

    CASE
        WHEN Category_Loss_Orders = Subcategory_Loss_Orders
         AND ABS(
             Category_Operating_Loss
             - Subcategory_Operating_Loss
         ) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW'
    END AS Validation_Status

FROM Reconciliation

ORDER BY Category;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 13J: SALES CHANNEL PROFITABILITY DETERIORATION
-- JAN-SEP 2024 VS JAN-SEP 2026
-- =====================================================

WITH Channel_Yearly AS (
    SELECT
        Sales_Channel,
        YEAR(Order_Date) AS Sales_Year,

        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Revenue,
        SUM(Operating_Profit) AS Operating_Profit,
        SUM(COGS) AS Total_COGS,
        SUM(Discount_Amount) AS Total_Discount,
        SUM(Gross_Sales) AS Gross_Sales

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
      AND YEAR(Order_Date) IN (2024, 2026)
      AND MONTH(Order_Date) BETWEEN 1 AND 9

    GROUP BY
        Sales_Channel,
        YEAR(Order_Date)
),

Channel_KPIs AS (
    SELECT
        Sales_Channel,
        Sales_Year,
        Revenue,
        Operating_Profit,

        100.0 * Operating_Profit
            / NULLIF(Revenue, 0) AS Operating_Margin,

        100.0 * Total_COGS
            / NULLIF(Revenue, 0) AS COGS_Ratio,

        100.0 * Total_Discount
            / NULLIF(Gross_Sales, 0) AS Discount_Rate

    FROM Channel_Yearly
),

Channel_Comparison AS (
    SELECT
        Sales_Channel,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Revenue END) AS Revenue_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Revenue END) AS Revenue_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Operating_Margin END) AS Margin_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Operating_Margin END) AS Margin_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN COGS_Ratio END) AS COGS_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN COGS_Ratio END) AS COGS_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Discount_Rate END) AS Discount_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Discount_Rate END) AS Discount_2026

    FROM Channel_KPIs

    GROUP BY Sales_Channel
)

SELECT
    Sales_Channel,
    Revenue_2024,
    Revenue_2026,

    CAST(Margin_2024 AS DECIMAL(10,2))
        AS Margin_2024_Pct,

    CAST(Margin_2026 AS DECIMAL(10,2))
        AS Margin_2026_Pct,

    CAST(
        Margin_2026 - Margin_2024
        AS DECIMAL(10,2)
    ) AS Margin_Change_PP,

    CAST(
        COGS_2026 - COGS_2024
        AS DECIMAL(10,2)
    ) AS COGS_Change_PP,

    CAST(
        Discount_2026 - Discount_2024
        AS DECIMAL(10,2)
    ) AS Discount_Change_PP,

    DENSE_RANK() OVER (
        ORDER BY Margin_2026 - Margin_2024 ASC
    ) AS Margin_Deterioration_Rank

FROM Channel_Comparison

ORDER BY Margin_Deterioration_Rank;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 13K: CATEGORY × CHANNEL PROFITABILITY RISK
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Category_Channel_KPIs AS (
    SELECT
        p.Category,
        s.Sales_Channel,

        COUNT(*) AS Completed_Orders,

        SUM(s.Net_Revenue) AS Total_Revenue,
        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(CASE
            WHEN s.Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0
            THEN s.Operating_Profit
            ELSE 0
        END) AS Total_Operating_Loss

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        p.Category,
        s.Sales_Channel
),

Risk_Metrics AS (
    SELECT
        *,

        CAST(
            100.0 * Total_Operating_Profit
            / NULLIF(Total_Revenue, 0)
            AS DECIMAL(10,2)
        ) AS Operating_Margin_Pct,

        CAST(
            100.0 * Loss_Making_Orders
            / NULLIF(Completed_Orders, 0)
            AS DECIMAL(10,2)
        ) AS Loss_Making_Order_Pct

    FROM Category_Channel_KPIs
)

SELECT
    Category,
    Sales_Channel,
    Completed_Orders,
    Total_Revenue,
    Total_Operating_Profit,
    Operating_Margin_Pct,
    Loss_Making_Orders,
    Loss_Making_Order_Pct,
    Total_Operating_Loss,

    CASE
        WHEN Operating_Margin_Pct < 20
          OR Loss_Making_Order_Pct >= 3
            THEN 'High Risk'

        WHEN Operating_Margin_Pct < 24
          OR Loss_Making_Order_Pct >= 2
            THEN 'Moderate Risk'

        ELSE 'Low Risk'
    END AS Profitability_Risk_Level,

    DENSE_RANK() OVER (
        ORDER BY Operating_Margin_Pct ASC
    ) AS Margin_Risk_Rank

FROM Risk_Metrics

ORDER BY
    Margin_Risk_Rank,
    Loss_Making_Order_Pct DESC;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 13L: FINAL PROFITABILITY VALIDATION
-- =====================================================

WITH Category_Channel_Summary AS (
    SELECT
        p.Category,
        s.Sales_Channel,

        COUNT(*) AS Completed_Orders,
        SUM(s.Net_Revenue) AS Total_Revenue,
        SUM(s.Operating_Profit) AS Total_Operating_Profit,

        SUM(CASE
            WHEN s.Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders,

        SUM(CASE
            WHEN s.Operating_Profit < 0
            THEN s.Operating_Profit
            ELSE 0
        END) AS Total_Operating_Loss

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        p.Category,
        s.Sales_Channel
),

Summary_Totals AS (
    SELECT
        COUNT(*) AS Category_Channel_Combinations,
        COUNT(DISTINCT Category) AS Total_Categories,
        COUNT(DISTINCT Sales_Channel) AS Total_Channels,
        SUM(Completed_Orders) AS Completed_Orders,
        SUM(Total_Revenue) AS Total_Revenue,
        SUM(Total_Operating_Profit) AS Total_Operating_Profit,
        SUM(Loss_Making_Orders) AS Loss_Making_Orders,
        SUM(Total_Operating_Loss) AS Total_Operating_Loss
    FROM Category_Channel_Summary
),

Source_Totals AS (
    SELECT
        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Total_Revenue,
        SUM(Operating_Profit) AS Total_Operating_Profit,

        SUM(CASE
            WHEN Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders,

        SUM(CASE
            WHEN Operating_Profit < 0
            THEN Operating_Profit
            ELSE 0
        END) AS Total_Operating_Loss

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
)

SELECT
    a.Category_Channel_Combinations,
    a.Total_Categories,
    a.Total_Channels,
    a.Completed_Orders,
    a.Total_Revenue,
    a.Total_Operating_Profit,
    a.Loss_Making_Orders,
    a.Total_Operating_Loss,

    CASE
        WHEN a.Category_Channel_Combinations = 16
         AND a.Total_Categories = 4
         AND a.Total_Channels = 4
         AND a.Completed_Orders = b.Completed_Orders
         AND ABS(a.Total_Revenue - b.Total_Revenue) <= 0.05
         AND ABS(
             a.Total_Operating_Profit
             - b.Total_Operating_Profit
         ) <= 0.05
         AND a.Loss_Making_Orders = b.Loss_Making_Orders
         AND ABS(
             a.Total_Operating_Loss
             - b.Total_Operating_Loss
         ) <= 0.05
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Summary_Totals a
CROSS JOIN Source_Totals b;
GO





USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14A: CUSTOMER PURCHASE FREQUENCY ANALYSIS
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Customer_Purchases AS (
    SELECT
        c.Customer_ID,
        c.Segment,

        COUNT(s.Order_ID) AS Completed_Orders,
        COALESCE(SUM(s.Net_Revenue), 0) AS Total_Revenue,
        COALESCE(SUM(s.Operating_Profit), 0) AS Total_Profit

    FROM raw.dim_customers c

    LEFT JOIN raw.fact_sales s
        ON c.Customer_ID = s.Customer_ID
       AND s.Order_Status = 'Completed'

    GROUP BY
        c.Customer_ID,
        c.Segment
),

Customer_Frequency AS (
    SELECT
        *,

        CASE
            WHEN Completed_Orders = 0 THEN 'No Purchase'
            WHEN Completed_Orders = 1 THEN 'One-Time'
            WHEN Completed_Orders BETWEEN 2 AND 5 THEN '2-5 Orders'
            WHEN Completed_Orders BETWEEN 6 AND 10 THEN '6-10 Orders'
            ELSE '11+ Orders'
        END AS Purchase_Frequency_Group

    FROM Customer_Purchases
),

Frequency_Summary AS (
    SELECT
        Purchase_Frequency_Group,

        COUNT(*) AS Total_Customers,
        SUM(Completed_Orders) AS Total_Orders,
        SUM(Total_Revenue) AS Total_Revenue,
        SUM(Total_Profit) AS Total_Profit

    FROM Customer_Frequency

    GROUP BY Purchase_Frequency_Group
)

SELECT
    Purchase_Frequency_Group,
    Total_Customers,
    Total_Orders,
    Total_Revenue,
    Total_Profit,

    CAST(
        100.0 * Total_Customers
        / NULLIF(SUM(Total_Customers) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Customer_Share_Pct,

    CAST(
        100.0 * Total_Revenue
        / NULLIF(SUM(Total_Revenue) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Share_Pct,

    CAST(
        1.0 * Total_Orders
        / NULLIF(Total_Customers, 0)
        AS DECIMAL(10,2)
    ) AS Average_Orders_Per_Customer

FROM Frequency_Summary

ORDER BY
    CASE Purchase_Frequency_Group
        WHEN 'No Purchase' THEN 1
        WHEN 'One-Time' THEN 2
        WHEN '2-5 Orders' THEN 3
        WHEN '6-10 Orders' THEN 4
        WHEN '11+ Orders' THEN 5
    END;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14B: YEAR-OVER-YEAR CUSTOMER RETENTION
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Customer_Yearly AS (
    SELECT DISTINCT
        Customer_ID,
        YEAR(Order_Date) AS Purchase_Year

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
),

Annual_Retention AS (
    SELECT
        a.Purchase_Year AS Base_Year,

        COUNT(DISTINCT a.Customer_ID)
            AS Base_Year_Customers,

        COUNT(DISTINCT b.Customer_ID)
            AS Retained_Next_Year,

        COUNT(DISTINCT a.Customer_ID)
        - COUNT(DISTINCT b.Customer_ID)
            AS Not_Retained_Next_Year

    FROM Customer_Yearly a

    LEFT JOIN Customer_Yearly b
        ON a.Customer_ID = b.Customer_ID
       AND b.Purchase_Year = a.Purchase_Year + 1

    WHERE a.Purchase_Year < 2026

    GROUP BY a.Purchase_Year
)

SELECT
    Base_Year,
    Base_Year + 1 AS Comparison_Year,

    Base_Year_Customers,
    Retained_Next_Year,
    Not_Retained_Next_Year,

    CAST(
        100.0 * Retained_Next_Year
        / NULLIF(Base_Year_Customers, 0)
        AS DECIMAL(10,2)
    ) AS Customer_Retention_Rate_Pct,

    CAST(
        100.0 * Not_Retained_Next_Year
        / NULLIF(Base_Year_Customers, 0)
        AS DECIMAL(10,2)
    ) AS Customer_Non_Retention_Rate_Pct

FROM Annual_Retention

ORDER BY Base_Year;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14C: NEW VS RETURNING CUSTOMERS BY YEAR
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH First_Purchase AS (
    SELECT
        Customer_ID,
        MIN(Order_Date) AS First_Order_Date

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'

    GROUP BY Customer_ID
),

Customer_Yearly AS (
    SELECT DISTINCT
        Customer_ID,
        YEAR(Order_Date) AS Purchase_Year

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
),

Customer_Classification AS (
    SELECT
        cy.Customer_ID,
        cy.Purchase_Year,

        CASE
            WHEN YEAR(fp.First_Order_Date) = cy.Purchase_Year
                THEN 'New Customer'
            ELSE 'Returning Customer'
        END AS Customer_Type

    FROM Customer_Yearly cy

    INNER JOIN First_Purchase fp
        ON cy.Customer_ID = fp.Customer_ID
),

Annual_Summary AS (
    SELECT
        Purchase_Year,

        COUNT(*) AS Active_Customers,

        SUM(CASE
            WHEN Customer_Type = 'New Customer' THEN 1
            ELSE 0
        END) AS New_Customers,

        SUM(CASE
            WHEN Customer_Type = 'Returning Customer' THEN 1
            ELSE 0
        END) AS Returning_Customers

    FROM Customer_Classification

    GROUP BY Purchase_Year
)

SELECT
    Purchase_Year,
    Active_Customers,
    New_Customers,
    Returning_Customers,

    CAST(
        100.0 * New_Customers
        / NULLIF(Active_Customers, 0)
        AS DECIMAL(10,2)
    ) AS New_Customer_Share_Pct,

    CAST(
        100.0 * Returning_Customers
        / NULLIF(Active_Customers, 0)
        AS DECIMAL(10,2)
    ) AS Returning_Customer_Share_Pct,

    SUM(New_Customers) OVER (
        ORDER BY Purchase_Year
    ) AS Cumulative_New_Customers

FROM Annual_Summary

ORDER BY Purchase_Year;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14D: CUSTOMER REVENUE CONCENTRATION
-- PARETO ANALYSIS | COMPLETED ORDERS ONLY
-- =====================================================

WITH Customer_Revenue AS (
    SELECT
        c.Customer_ID,
        c.Segment,

        COUNT(s.Order_ID) AS Completed_Orders,
        COALESCE(SUM(s.Net_Revenue), 0) AS Total_Revenue

    FROM raw.dim_customers c

    LEFT JOIN raw.fact_sales s
        ON c.Customer_ID = s.Customer_ID
       AND s.Order_Status = 'Completed'

    GROUP BY
        c.Customer_ID,
        c.Segment
),

Customer_Ranking AS (
    SELECT
        Customer_ID,
        Segment,
        Completed_Orders,
        Total_Revenue,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, Customer_ID
        ) AS Revenue_Rank,

        COUNT(*) OVER () AS Total_Customers,

        SUM(Total_Revenue) OVER ()
            AS Company_Revenue,

        SUM(Total_Revenue) OVER (
            ORDER BY Total_Revenue DESC, Customer_ID
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS Cumulative_Revenue

    FROM Customer_Revenue
),

Concentration_Bands AS (
    SELECT
        CASE
            WHEN Revenue_Rank <= Total_Customers * 0.10
                THEN 'Top 10%'
            WHEN Revenue_Rank <= Total_Customers * 0.20
                THEN 'Next 10%'
            WHEN Revenue_Rank <= Total_Customers * 0.50
                THEN 'Next 30%'
            ELSE 'Bottom 50%'
        END AS Customer_Band,

        Completed_Orders,
        Total_Revenue,
        Company_Revenue,
        Cumulative_Revenue

    FROM Customer_Ranking
)

SELECT
    Customer_Band,

    COUNT(*) AS Customers,
    SUM(Completed_Orders) AS Completed_Orders,
    SUM(Total_Revenue) AS Total_Revenue,

    CAST(
        100.0 * SUM(Total_Revenue)
        / NULLIF(MAX(Company_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Share_Pct

FROM Concentration_Bands

GROUP BY Customer_Band

ORDER BY
    CASE Customer_Band
        WHEN 'Top 10%' THEN 1
        WHEN 'Next 10%' THEN 2
        WHEN 'Next 30%' THEN 3
        ELSE 4
    END;
GO









USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14E: CUSTOMER RECENCY & INACTIVITY ANALYSIS
-- COMPLETED ORDERS ONLY
-- REPORTING DATE: 2026-09-30
-- =====================================================

DECLARE @Report_Date DATE = '2026-09-30';

WITH Customer_Activity AS (
    SELECT
        c.Customer_ID,
        c.Segment,

        MAX(s.Order_Date) AS Last_Purchase_Date,

        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(
            SUM(s.Net_Revenue), 0
        ) AS Historical_Revenue,

        COALESCE(
            SUM(s.Operating_Profit), 0
        ) AS Historical_Profit

    FROM raw.dim_customers c

    LEFT JOIN raw.fact_sales s
        ON c.Customer_ID = s.Customer_ID
       AND s.Order_Status = 'Completed'
       AND s.Order_Date <= @Report_Date

    GROUP BY
        c.Customer_ID,
        c.Segment
),

Customer_Recency AS (
    SELECT
        *,

        DATEDIFF(
            DAY, Last_Purchase_Date, @Report_Date
        ) AS Days_Since_Last_Purchase

    FROM Customer_Activity
),

Recency_Groups AS (
    SELECT
        *,

        CASE
            WHEN Last_Purchase_Date IS NULL
                THEN 'No Purchase'
            WHEN Days_Since_Last_Purchase <= 30
                THEN 'Active: 0-30 Days'
            WHEN Days_Since_Last_Purchase <= 60
                THEN 'Watchlist: 31-60 Days'
            WHEN Days_Since_Last_Purchase <= 90
                THEN 'At Risk: 61-90 Days'
            ELSE 'Inactive: 90+ Days'
        END AS Recency_Status

    FROM Customer_Recency
)

SELECT
    Recency_Status,

    COUNT(*) AS Customers,
    SUM(Completed_Orders) AS Completed_Orders,
    SUM(Historical_Revenue) AS Historical_Revenue,
    SUM(Historical_Profit) AS Historical_Profit,

    CAST(
        100.0 * COUNT(*)
        / NULLIF(SUM(COUNT(*)) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Customer_Share_Pct,

    CAST(
        100.0 * SUM(Historical_Revenue)
        / NULLIF(
            SUM(SUM(Historical_Revenue)) OVER (), 0
        )
        AS DECIMAL(10,2)
    ) AS Historical_Revenue_Share_Pct

FROM Recency_Groups

GROUP BY Recency_Status

ORDER BY
    CASE Recency_Status
        WHEN 'Active: 0-30 Days' THEN 1
        WHEN 'Watchlist: 31-60 Days' THEN 2
        WHEN 'At Risk: 61-90 Days' THEN 3
        WHEN 'Inactive: 90+ Days' THEN 4
        ELSE 5
    END;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14F: CUSTOMER INACTIVITY BY SEGMENT
-- REPORTING DATE: 2026-09-30
-- =====================================================

DECLARE @Report_Date DATE = '2026-09-30';

WITH Customer_Activity AS (
    SELECT
        c.Customer_ID,
        c.Segment,

        MAX(s.Order_Date) AS Last_Purchase_Date,

        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(
            SUM(s.Net_Revenue), 0
        ) AS Historical_Revenue

    FROM raw.dim_customers c

    LEFT JOIN raw.fact_sales s
        ON c.Customer_ID = s.Customer_ID
       AND s.Order_Status = 'Completed'
       AND s.Order_Date <= @Report_Date

    GROUP BY
        c.Customer_ID,
        c.Segment
),

Customer_Recency AS (
    SELECT
        *,

        DATEDIFF(
            DAY, Last_Purchase_Date, @Report_Date
        ) AS Days_Since_Last_Purchase

    FROM Customer_Activity
),

Segment_Summary AS (
    SELECT
        Segment,

        COUNT(*) AS Total_Customers,

        SUM(CASE
            WHEN Days_Since_Last_Purchase <= 30
            THEN 1 ELSE 0
        END) AS Active_Customers,

        SUM(CASE
            WHEN Days_Since_Last_Purchase > 90
              OR Last_Purchase_Date IS NULL
            THEN 1 ELSE 0
        END) AS Inactive_Customers,

        SUM(Historical_Revenue) AS Historical_Revenue,

        SUM(CASE
            WHEN Days_Since_Last_Purchase > 90
              OR Last_Purchase_Date IS NULL
            THEN Historical_Revenue ELSE 0
        END) AS Inactive_Customer_Revenue

    FROM Customer_Recency

    GROUP BY Segment
)

SELECT
    Segment,
    Total_Customers,
    Active_Customers,
    Inactive_Customers,

    CAST(
        100.0 * Inactive_Customers
        / NULLIF(Total_Customers, 0)
        AS DECIMAL(10,2)
    ) AS Inactivity_Rate_Pct,

    Historical_Revenue,
    Inactive_Customer_Revenue,

    CAST(
        100.0 * Inactive_Customer_Revenue
        / NULLIF(Historical_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Inactive_Revenue_Share_Pct,

    DENSE_RANK() OVER (
        ORDER BY
            1.0 * Inactive_Customers
            / NULLIF(Total_Customers, 0) DESC
    ) AS Inactivity_Risk_Rank

FROM Segment_Summary

ORDER BY Inactivity_Risk_Rank;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14G: HIGH-VALUE INACTIVE CUSTOMERS
-- REPORTING DATE: 2026-09-30
-- =====================================================

DECLARE @Report_Date DATE = '2026-09-30';

WITH Customer_Activity AS (
    SELECT
        c.Customer_ID,
        c.Customer_Name,
        c.Segment,
        c.Industry,

        MAX(s.Order_Date) AS Last_Purchase_Date,
        COUNT(s.Order_ID) AS Completed_Orders,
        COALESCE(SUM(s.Net_Revenue), 0) AS Historical_Revenue,
        COALESCE(SUM(s.Operating_Profit), 0) AS Historical_Profit

    FROM raw.dim_customers c

    LEFT JOIN raw.fact_sales s
        ON c.Customer_ID = s.Customer_ID
       AND s.Order_Status = 'Completed'
       AND s.Order_Date <= @Report_Date

    GROUP BY
        c.Customer_ID,
        c.Customer_Name,
        c.Segment,
        c.Industry
),

Customer_Value AS (
    SELECT
        *,

        DATEDIFF(
            DAY, Last_Purchase_Date, @Report_Date
        ) AS Days_Since_Last_Purchase,

        NTILE(4) OVER (
            ORDER BY Historical_Revenue DESC, Customer_ID
        ) AS Revenue_Quartile

    FROM Customer_Activity
),

High_Value_Inactive AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY Historical_Revenue DESC, Customer_ID
        ) AS Priority_Rank

    FROM Customer_Value

    WHERE Revenue_Quartile = 1
      AND Days_Since_Last_Purchase > 90
)

SELECT TOP (20)
    Priority_Rank,
    Customer_ID,
    Customer_Name,
    Segment,
    Industry,
    Last_Purchase_Date,
    Days_Since_Last_Purchase,
    Completed_Orders,
    Historical_Revenue,
    Historical_Profit,

    CAST(
        100.0 * Historical_Profit
        / NULLIF(Historical_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Historical_Operating_Margin_Pct

FROM High_Value_Inactive

ORDER BY Priority_Rank;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14H: HIGH-VALUE INACTIVE CUSTOMER EXPOSURE
-- REPORTING DATE: 2026-09-30
-- =====================================================

DECLARE @Report_Date DATE = '2026-09-30';

WITH Customer_Activity AS (
    SELECT
        c.Customer_ID,
        c.Segment,

        MAX(s.Order_Date) AS Last_Purchase_Date,
        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(
            SUM(s.Net_Revenue), 0
        ) AS Historical_Revenue,

        COALESCE(
            SUM(s.Operating_Profit), 0
        ) AS Historical_Profit

    FROM raw.dim_customers c

    LEFT JOIN raw.fact_sales s
        ON c.Customer_ID = s.Customer_ID
       AND s.Order_Status = 'Completed'
       AND s.Order_Date <= @Report_Date

    GROUP BY
        c.Customer_ID,
        c.Segment
),

Customer_Value AS (
    SELECT
        *,

        DATEDIFF(
            DAY, Last_Purchase_Date, @Report_Date
        ) AS Days_Since_Last_Purchase,

        NTILE(4) OVER (
            ORDER BY Historical_Revenue DESC, Customer_ID
        ) AS Revenue_Quartile

    FROM Customer_Activity
),

Segment_Exposure AS (
    SELECT
        Segment,

        COUNT(*) AS Total_Customers,

        SUM(Historical_Revenue)
            AS Segment_Historical_Revenue,

        SUM(CASE
            WHEN Revenue_Quartile = 1
             AND Days_Since_Last_Purchase > 90
            THEN 1 ELSE 0
        END) AS High_Value_Inactive_Customers,

        SUM(CASE
            WHEN Revenue_Quartile = 1
             AND Days_Since_Last_Purchase > 90
            THEN Historical_Revenue ELSE 0
        END) AS High_Value_Inactive_Revenue,

        SUM(CASE
            WHEN Revenue_Quartile = 1
             AND Days_Since_Last_Purchase > 90
            THEN Historical_Profit ELSE 0
        END) AS High_Value_Inactive_Profit

    FROM Customer_Value

    GROUP BY Segment
)

SELECT
    Segment,
    Total_Customers,
    High_Value_Inactive_Customers,

    CAST(
        100.0 * High_Value_Inactive_Customers
        / NULLIF(Total_Customers, 0)
        AS DECIMAL(10,2)
    ) AS High_Value_Inactive_Customer_Pct,

    Segment_Historical_Revenue,
    High_Value_Inactive_Revenue,
    High_Value_Inactive_Profit,

    CAST(
        100.0 * High_Value_Inactive_Revenue
        / NULLIF(Segment_Historical_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Historical_Revenue_Exposure_Pct,

    DENSE_RANK() OVER (
        ORDER BY High_Value_Inactive_Revenue DESC
    ) AS Exposure_Rank

FROM Segment_Exposure

ORDER BY Exposure_Rank;
GO









USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14I: MONTHLY ACTIVE CUSTOMER TREND
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Monthly_Activity AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,

        COUNT(DISTINCT Customer_ID) AS Active_Customers,
        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Monthly_Revenue

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'

    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
),

Monthly_Comparison AS (
    SELECT
        Month_Start,
        Active_Customers,
        Completed_Orders,
        Monthly_Revenue,

        LAG(Active_Customers, 1) OVER (
            ORDER BY Month_Start
        ) AS Previous_Month_Customers,

        LAG(Active_Customers, 12) OVER (
            ORDER BY Month_Start
        ) AS Previous_Year_Customers

    FROM Monthly_Activity
)

SELECT
    Month_Start,
    Active_Customers,
    Completed_Orders,
    Monthly_Revenue,

    CAST(
        1.0 * Completed_Orders
        / NULLIF(Active_Customers, 0)
        AS DECIMAL(10,2)
    ) AS Orders_Per_Active_Customer,

    CAST(
        100.0 * (
            Active_Customers - Previous_Month_Customers
        )
        / NULLIF(Previous_Month_Customers, 0)
        AS DECIMAL(10,2)
    ) AS Customer_MoM_Growth_Pct,

    CAST(
        100.0 * (
            Active_Customers - Previous_Year_Customers
        )
        / NULLIF(Previous_Year_Customers, 0)
        AS DECIMAL(10,2)
    ) AS Customer_YoY_Growth_Pct

FROM Monthly_Comparison

ORDER BY Month_Start;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14J: CUSTOMER ENGAGEMENT COMPARISON
-- JAN-SEP 2024 VS JAN-SEP 2026
-- =====================================================

WITH Yearly_Engagement AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,

        COUNT(DISTINCT Customer_ID) AS Active_Customers,
        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Total_Revenue,
        SUM(Operating_Profit) AS Total_Operating_Profit

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
      AND YEAR(Order_Date) IN (2024, 2026)
      AND MONTH(Order_Date) BETWEEN 1 AND 9

    GROUP BY YEAR(Order_Date)
),

Engagement_Comparison AS (
    SELECT
        MAX(CASE WHEN Sales_Year = 2024
            THEN Active_Customers END) AS Customers_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Active_Customers END) AS Customers_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Completed_Orders END) AS Orders_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Completed_Orders END) AS Orders_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Total_Revenue END) AS Revenue_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Total_Revenue END) AS Revenue_2026

    FROM Yearly_Engagement
)

SELECT
    Customers_2024,
    Customers_2026,

    CAST(
        100.0 * (Customers_2026 - Customers_2024)
        / NULLIF(Customers_2024, 0)
        AS DECIMAL(10,2)
    ) AS Active_Customer_Change_Pct,

    Orders_2024,
    Orders_2026,

    CAST(
        100.0 * (Orders_2026 - Orders_2024)
        / NULLIF(Orders_2024, 0)
        AS DECIMAL(10,2)
    ) AS Order_Change_Pct,

    Revenue_2024,
    Revenue_2026,

    CAST(
        100.0 * (Revenue_2026 - Revenue_2024)
        / NULLIF(Revenue_2024, 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Change_Pct,

    CAST(
        1.0 * Orders_2024
        / NULLIF(Customers_2024, 0)
        AS DECIMAL(10,2)
    ) AS Orders_Per_Customer_2024,

    CAST(
        1.0 * Orders_2026
        / NULLIF(Customers_2026, 0)
        AS DECIMAL(10,2)
    ) AS Orders_Per_Customer_2026

FROM Engagement_Comparison;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14K: REVENUE PER CUSTOMER & ORDER VALUE
-- JAN-SEP 2024 VS JAN-SEP 2026
-- =====================================================

WITH Yearly_Metrics AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,

        COUNT(DISTINCT Customer_ID) AS Active_Customers,
        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Total_Revenue

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
      AND YEAR(Order_Date) IN (2024, 2026)
      AND MONTH(Order_Date) BETWEEN 1 AND 9

    GROUP BY YEAR(Order_Date)
),

Customer_KPIs AS (
    SELECT
        Sales_Year,

        1.0 * Total_Revenue
            / NULLIF(Completed_Orders, 0)
            AS Average_Order_Value,

        1.0 * Total_Revenue
            / NULLIF(Active_Customers, 0)
            AS Revenue_Per_Customer,

        1.0 * Completed_Orders
            / NULLIF(Active_Customers, 0)
            AS Orders_Per_Customer

    FROM Yearly_Metrics
),

KPI_Comparison AS (
    SELECT
        MAX(CASE WHEN Sales_Year = 2024
            THEN Average_Order_Value END) AS AOV_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Average_Order_Value END) AS AOV_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Revenue_Per_Customer END) AS RPC_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Revenue_Per_Customer END) AS RPC_2026,

        MAX(CASE WHEN Sales_Year = 2024
            THEN Orders_Per_Customer END) AS Frequency_2024,

        MAX(CASE WHEN Sales_Year = 2026
            THEN Orders_Per_Customer END) AS Frequency_2026

    FROM Customer_KPIs
)

SELECT
    CAST(AOV_2024 AS DECIMAL(18,2))
        AS AOV_2024,

    CAST(AOV_2026 AS DECIMAL(18,2))
        AS AOV_2026,

    CAST(
        100.0 * (AOV_2026 - AOV_2024)
        / NULLIF(AOV_2024, 0)
        AS DECIMAL(10,2)
    ) AS AOV_Change_Pct,

    CAST(RPC_2024 AS DECIMAL(18,2))
        AS Revenue_Per_Customer_2024,

    CAST(RPC_2026 AS DECIMAL(18,2))
        AS Revenue_Per_Customer_2026,

    CAST(
        100.0 * (RPC_2026 - RPC_2024)
        / NULLIF(RPC_2024, 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Per_Customer_Change_Pct,

    CAST(Frequency_2024 AS DECIMAL(10,2))
        AS Orders_Per_Customer_2024,

    CAST(Frequency_2026 AS DECIMAL(10,2))
        AS Orders_Per_Customer_2026,

    CAST(
        100.0 * (Frequency_2026 - Frequency_2024)
        / NULLIF(Frequency_2024, 0)
        AS DECIMAL(10,2)
    ) AS Purchase_Frequency_Change_Pct

FROM KPI_Comparison;
GO









USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 14L: FINAL CUSTOMER ANALYSIS VALIDATION
-- REPORTING DATE: 2026-09-30
-- =====================================================

DECLARE @Report_Date DATE = '2026-09-30';

WITH Customer_Summary AS (
    SELECT
        c.Customer_ID,

        MAX(s.Order_Date) AS Last_Purchase_Date,
        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(SUM(s.Net_Revenue), 0)
            AS Total_Revenue,

        COALESCE(SUM(s.Operating_Profit), 0)
            AS Total_Operating_Profit

    FROM raw.dim_customers c

    LEFT JOIN raw.fact_sales s
        ON c.Customer_ID = s.Customer_ID
       AND s.Order_Status = 'Completed'
       AND s.Order_Date <= @Report_Date

    GROUP BY c.Customer_ID
),

Customer_Totals AS (
    SELECT
        COUNT(*) AS Total_Customers,

        SUM(Completed_Orders) AS Completed_Orders,

        SUM(Total_Revenue) AS Total_Revenue,

        SUM(Total_Operating_Profit)
            AS Total_Operating_Profit,

        SUM(CASE
            WHEN DATEDIFF(
                DAY, Last_Purchase_Date, @Report_Date
            ) > 90
            THEN 1 ELSE 0
        END) AS Inactive_Customers

    FROM Customer_Summary
),

Source_Totals AS (
    SELECT
        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Total_Revenue,
        SUM(Operating_Profit) AS Total_Operating_Profit

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
      AND Order_Date <= @Report_Date
)

SELECT
    c.Total_Customers,
    c.Completed_Orders,
    c.Total_Revenue,
    c.Total_Operating_Profit,
    c.Inactive_Customers,

    CASE
        WHEN c.Total_Customers = 4000
         AND c.Completed_Orders = s.Completed_Orders
         AND ABS(c.Total_Revenue - s.Total_Revenue) <= 0.05
         AND ABS(
             c.Total_Operating_Profit
             - s.Total_Operating_Profit
         ) <= 0.05
         AND c.Inactive_Customers = 1340
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Customer_Totals c
CROSS JOIN Source_Totals s;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 15A: TOP 20 PRODUCTS BY REVENUE
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Product_Performance AS (
    SELECT
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory,

        COUNT(s.Order_ID) AS Completed_Orders,
        COALESCE(SUM(s.Quantity), 0) AS Units_Sold,
        COALESCE(SUM(s.Net_Revenue), 0) AS Total_Revenue,
        COALESCE(SUM(s.Operating_Profit), 0) AS Total_Operating_Profit

    FROM raw.dim_products p

    LEFT JOIN raw.fact_sales s
        ON p.Product_ID = s.Product_ID
       AND s.Order_Status = 'Completed'

    GROUP BY
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory
),

Product_Ranking AS (
    SELECT
        *,

        CAST(
            100.0 * Total_Operating_Profit
            / NULLIF(Total_Revenue, 0)
            AS DECIMAL(10,2)
        ) AS Operating_Margin_Pct,

        CAST(
            100.0 * Total_Revenue
            / NULLIF(SUM(Total_Revenue) OVER (), 0)
            AS DECIMAL(10,2)
        ) AS Revenue_Contribution_Pct,

        DENSE_RANK() OVER (
            ORDER BY Total_Revenue DESC
        ) AS Revenue_Rank,

        DENSE_RANK() OVER (
            ORDER BY Total_Operating_Profit DESC
        ) AS Profit_Rank

    FROM Product_Performance
)

SELECT TOP (20)
    Product_ID,
    Product_Name,
    Category,
    Subcategory,
    Completed_Orders,
    Units_Sold,
    Total_Revenue,
    Total_Operating_Profit,
    Operating_Margin_Pct,
    Revenue_Contribution_Pct,
    Revenue_Rank,
    Profit_Rank

FROM Product_Ranking

ORDER BY Revenue_Rank, Product_ID;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 15B: PRODUCT PROFITABILITY CLASSIFICATION
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Product_Performance AS (
    SELECT
        p.Product_ID,
        p.Category,

        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(SUM(s.Net_Revenue), 0)
            AS Total_Revenue,

        COALESCE(SUM(s.Operating_Profit), 0)
            AS Total_Operating_Profit

    FROM raw.dim_products p

    LEFT JOIN raw.fact_sales s
        ON p.Product_ID = s.Product_ID
       AND s.Order_Status = 'Completed'

    GROUP BY
        p.Product_ID,
        p.Category
),

Product_Margins AS (
    SELECT
        *,

        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
            AS Operating_Margin_Pct

    FROM Product_Performance
),

Profitability_Groups AS (
    SELECT
        *,

        CASE
            WHEN Completed_Orders = 0
                THEN 'No Sales'
            WHEN Operating_Margin_Pct < 0
                THEN 'Loss Making'
            WHEN Operating_Margin_Pct < 15
                THEN 'Low Margin'
            WHEN Operating_Margin_Pct < 25
                THEN 'Moderate Margin'
            ELSE 'High Margin'
        END AS Profitability_Group

    FROM Product_Margins
)

SELECT
    Profitability_Group,

    COUNT(*) AS Total_Products,

    SUM(Completed_Orders) AS Completed_Orders,

    SUM(Total_Revenue) AS Total_Revenue,

    SUM(Total_Operating_Profit)
        AS Total_Operating_Profit,

    CAST(
        100.0 * SUM(Total_Operating_Profit)
        / NULLIF(SUM(Total_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Group_Operating_Margin_Pct,

    CAST(
        100.0 * SUM(Total_Revenue)
        / NULLIF(
            SUM(SUM(Total_Revenue)) OVER (), 0
        )
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct

FROM Profitability_Groups

GROUP BY Profitability_Group

ORDER BY
    CASE Profitability_Group
        WHEN 'Loss Making' THEN 1
        WHEN 'Low Margin' THEN 2
        WHEN 'Moderate Margin' THEN 3
        WHEN 'High Margin' THEN 4
        ELSE 5
    END;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 15C: HIGH-REVENUE, LOW-MARGIN PRODUCTS
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Product_Performance AS (
    SELECT
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory,

        COUNT(s.Order_ID) AS Completed_Orders,
        SUM(s.Quantity) AS Units_Sold,
        SUM(s.Net_Revenue) AS Total_Revenue,
        SUM(s.COGS) AS Total_COGS,
        SUM(s.Discount_Amount) AS Total_Discount,
        SUM(s.Operating_Profit) AS Total_Operating_Profit

    FROM raw.dim_products p

    INNER JOIN raw.fact_sales s
        ON p.Product_ID = s.Product_ID

    WHERE s.Order_Status = 'Completed'

    GROUP BY
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory
),

Product_Margins AS (
    SELECT
        *,

        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
            AS Operating_Margin_Pct,

        100.0 * Total_COGS
        / NULLIF(Total_Revenue, 0)
            AS COGS_Ratio_Pct,

        100.0 * Total_Discount
        / NULLIF(Total_Revenue + Total_Discount, 0)
            AS Discount_Rate_Pct

    FROM Product_Performance
),

Low_Margin_Products AS (
    SELECT
        *,

        DENSE_RANK() OVER (
            ORDER BY Total_Revenue DESC
        ) AS Revenue_Priority_Rank

    FROM Product_Margins

    WHERE Operating_Margin_Pct >= 0
      AND Operating_Margin_Pct < 15
)

SELECT TOP (20)
    Revenue_Priority_Rank,
    Product_ID,
    Product_Name,
    Category,
    Subcategory,
    Completed_Orders,
    Units_Sold,
    Total_Revenue,
    Total_Operating_Profit,

    CAST(Operating_Margin_Pct AS DECIMAL(10,2))
        AS Operating_Margin_Pct,

    CAST(COGS_Ratio_Pct AS DECIMAL(10,2))
        AS COGS_Ratio_Pct,

    CAST(Discount_Rate_Pct AS DECIMAL(10,2))
        AS Discount_Rate_Pct

FROM Low_Margin_Products

ORDER BY Revenue_Priority_Rank, Product_ID;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 15D: PRODUCT REVENUE CONCENTRATION
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Product_Revenue AS (
    SELECT
        p.Product_ID,
        p.Category,

        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(SUM(s.Net_Revenue), 0)
            AS Total_Revenue,

        COALESCE(SUM(s.Operating_Profit), 0)
            AS Total_Operating_Profit

    FROM raw.dim_products p

    LEFT JOIN raw.fact_sales s
        ON p.Product_ID = s.Product_ID
       AND s.Order_Status = 'Completed'

    GROUP BY
        p.Product_ID,
        p.Category
),

Product_Ranking AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, Product_ID
        ) AS Revenue_Rank,

        COUNT(*) OVER () AS Total_Products

    FROM Product_Revenue
),

Product_Bands AS (
    SELECT
        *,

        CASE
            WHEN Revenue_Rank <= Total_Products * 0.10
                THEN 'Top 10%'
            WHEN Revenue_Rank <= Total_Products * 0.20
                THEN 'Next 10%'
            WHEN Revenue_Rank <= Total_Products * 0.50
                THEN 'Next 30%'
            ELSE 'Bottom 50%'
        END AS Product_Band

    FROM Product_Ranking
)

SELECT
    Product_Band,

    COUNT(*) AS Products,
    SUM(Completed_Orders) AS Completed_Orders,
    SUM(Total_Revenue) AS Total_Revenue,
    SUM(Total_Operating_Profit) AS Total_Operating_Profit,

    CAST(
        100.0 * SUM(Total_Revenue)
        / NULLIF(
            SUM(SUM(Total_Revenue)) OVER (), 0
        )
        AS DECIMAL(10,2)
    ) AS Revenue_Share_Pct,

    CAST(
        100.0 * SUM(Total_Operating_Profit)
        / NULLIF(SUM(Total_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct

FROM Product_Bands

GROUP BY Product_Band

ORDER BY
    CASE Product_Band
        WHEN 'Top 10%' THEN 1
        WHEN 'Next 10%' THEN 2
        WHEN 'Next 30%' THEN 3
        ELSE 4
    END;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 15E: PRODUCT MARGIN DETERIORATION
-- JAN-SEP 2024 VS JAN-SEP 2026
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Product_Yearly AS (
    SELECT
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory,

        YEAR(s.Order_Date) AS Sales_Year,

        COUNT(*) AS Completed_Orders,
        SUM(s.Net_Revenue) AS Total_Revenue,
        SUM(s.Operating_Profit) AS Total_Profit,
        SUM(s.COGS) AS Total_COGS,
        SUM(s.Discount_Amount) AS Total_Discount

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
      AND YEAR(s.Order_Date) IN (2024, 2026)
      AND MONTH(s.Order_Date) BETWEEN 1 AND 9

    GROUP BY
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory,
        YEAR(s.Order_Date)
),

Product_Comparison AS (
    SELECT
        Product_ID,
        Product_Name,
        Category,
        Subcategory,

        SUM(CASE WHEN Sales_Year = 2024
            THEN Total_Revenue ELSE 0 END) AS Revenue_2024,

        SUM(CASE WHEN Sales_Year = 2026
            THEN Total_Revenue ELSE 0 END) AS Revenue_2026,

        SUM(CASE WHEN Sales_Year = 2024
            THEN Total_Profit ELSE 0 END) AS Profit_2024,

        SUM(CASE WHEN Sales_Year = 2026
            THEN Total_Profit ELSE 0 END) AS Profit_2026,

        SUM(CASE WHEN Sales_Year = 2024
            THEN Total_COGS ELSE 0 END) AS COGS_2024,

        SUM(CASE WHEN Sales_Year = 2026
            THEN Total_COGS ELSE 0 END) AS COGS_2026

    FROM Product_Yearly

    GROUP BY
        Product_ID,
        Product_Name,
        Category,
        Subcategory
),

Margin_Analysis AS (
    SELECT
        *,

        100.0 * Profit_2024
            / NULLIF(Revenue_2024, 0)
            AS Margin_2024_Pct,

        100.0 * Profit_2026
            / NULLIF(Revenue_2026, 0)
            AS Margin_2026_Pct,

        100.0 * COGS_2024
            / NULLIF(Revenue_2024, 0)
            AS COGS_2024_Pct,

        100.0 * COGS_2026
            / NULLIF(Revenue_2026, 0)
            AS COGS_2026_Pct

    FROM Product_Comparison
),

Product_Ranking AS (
    SELECT
        *,

        Margin_2026_Pct - Margin_2024_Pct
            AS Margin_Change_PP,

        COGS_2026_Pct - COGS_2024_Pct
            AS COGS_Change_PP,

        DENSE_RANK() OVER (
            ORDER BY
                Margin_2026_Pct - Margin_2024_Pct ASC
        ) AS Margin_Deterioration_Rank

    FROM Margin_Analysis

    WHERE Revenue_2024 > 0
      AND Revenue_2026 > 0
)

SELECT TOP (20)
    Margin_Deterioration_Rank,
    Product_ID,
    Product_Name,
    Category,
    Subcategory,

    Revenue_2024,
    Revenue_2026,

    CAST(Margin_2024_Pct AS DECIMAL(10,2))
        AS Margin_2024_Pct,

    CAST(Margin_2026_Pct AS DECIMAL(10,2))
        AS Margin_2026_Pct,

    CAST(Margin_Change_PP AS DECIMAL(10,2))
        AS Margin_Change_PP,

    CAST(COGS_Change_PP AS DECIMAL(10,2))
        AS COGS_Change_PP

FROM Product_Ranking

ORDER BY Margin_Deterioration_Rank, Product_ID;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 15F: PRODUCT PROFITABILITY RISK MATRIX
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Product_Performance AS (
    SELECT
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory,

        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(SUM(s.Net_Revenue), 0)
            AS Total_Revenue,

        COALESCE(SUM(s.Operating_Profit), 0)
            AS Total_Operating_Profit

    FROM raw.dim_products p

    LEFT JOIN raw.fact_sales s
        ON p.Product_ID = s.Product_ID
       AND s.Order_Status = 'Completed'

    GROUP BY
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory
),

Product_Metrics AS (
    SELECT
        *,

        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
            AS Operating_Margin_Pct,

        AVG(Total_Revenue) OVER ()
            AS Average_Product_Revenue

    FROM Product_Performance
),

Product_Risk AS (
    SELECT
        *,

        CASE
            WHEN Completed_Orders = 0
                THEN 'No Sales'
            WHEN Total_Revenue >= Average_Product_Revenue
             AND Operating_Margin_Pct < 15
                THEN 'High Revenue / Low Margin'
            WHEN Total_Revenue >= Average_Product_Revenue
             AND Operating_Margin_Pct >= 15
                THEN 'High Revenue / Healthy Margin'
            WHEN Total_Revenue < Average_Product_Revenue
             AND Operating_Margin_Pct < 15
                THEN 'Low Revenue / Low Margin'
            ELSE 'Low Revenue / Healthy Margin'
        END AS Risk_Category

    FROM Product_Metrics
)

SELECT
    Risk_Category,

    COUNT(*) AS Products,
    SUM(Completed_Orders) AS Completed_Orders,

    SUM(Total_Revenue) AS Total_Revenue,
    SUM(Total_Operating_Profit) AS Total_Operating_Profit,

    CAST(
        100.0 * SUM(Total_Operating_Profit)
        / NULLIF(SUM(Total_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * SUM(Total_Revenue)
        / NULLIF(
            SUM(SUM(Total_Revenue)) OVER (), 0
        )
        AS DECIMAL(10,2)
    ) AS Revenue_Contribution_Pct

FROM Product_Risk

GROUP BY Risk_Category

ORDER BY
    CASE Risk_Category
        WHEN 'High Revenue / Low Margin' THEN 1
        WHEN 'High Revenue / Healthy Margin' THEN 2
        WHEN 'Low Revenue / Low Margin' THEN 3
        WHEN 'Low Revenue / Healthy Margin' THEN 4
        ELSE 5
    END;
GO









USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 15G: PRODUCT PROFIT IMPROVEMENT SCENARIO
-- TARGET OPERATING MARGIN: 15%
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Product_Performance AS (
    SELECT
        p.Product_ID,
        p.Category,

        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(SUM(s.Net_Revenue), 0)
            AS Total_Revenue,

        COALESCE(SUM(s.Operating_Profit), 0)
            AS Total_Operating_Profit

    FROM raw.dim_products p

    LEFT JOIN raw.fact_sales s
        ON p.Product_ID = s.Product_ID
       AND s.Order_Status = 'Completed'

    GROUP BY
        p.Product_ID,
        p.Category
),

Product_Metrics AS (
    SELECT
        *,

        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
            AS Operating_Margin_Pct,

        AVG(Total_Revenue) OVER ()
            AS Average_Product_Revenue

    FROM Product_Performance
),

Priority_Products AS (
    SELECT
        *,

        Total_Revenue * 0.15
            AS Target_Operating_Profit,

        Total_Revenue * 0.15
            - Total_Operating_Profit
            AS Potential_Profit_Improvement

    FROM Product_Metrics

    WHERE Total_Revenue >= Average_Product_Revenue
      AND Operating_Margin_Pct < 15
)

SELECT
    COUNT(*) AS Priority_Products,

    SUM(Total_Revenue) AS Priority_Product_Revenue,

    SUM(Total_Operating_Profit)
        AS Current_Operating_Profit,

    CAST(
        100.0 * SUM(Total_Operating_Profit)
        / NULLIF(SUM(Total_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Current_Operating_Margin_Pct,

    CAST(
        SUM(Target_Operating_Profit)
        AS DECIMAL(18,2)
    ) AS Target_Operating_Profit,

    CAST(
        SUM(Potential_Profit_Improvement)
        AS DECIMAL(18,2)
    ) AS Potential_Profit_Improvement,

    CAST(
        100.0 * SUM(Potential_Profit_Improvement)
        / NULLIF(
            (SELECT SUM(Total_Operating_Profit)
             FROM Product_Performance), 0
        )
        AS DECIMAL(10,2)
    ) AS Company_Profit_Uplift_Pct

FROM Priority_Products;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 15H: FINAL PRODUCT ANALYSIS VALIDATION
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Product_Summary AS (
    SELECT
        p.Product_ID,

        COUNT(s.Order_ID) AS Completed_Orders,

        COALESCE(SUM(s.Net_Revenue), 0)
            AS Total_Revenue,

        COALESCE(SUM(s.Operating_Profit), 0)
            AS Total_Operating_Profit,

        SUM(CASE
            WHEN s.Operating_Profit < 0
            THEN 1 ELSE 0
        END) AS Loss_Making_Orders

    FROM raw.dim_products p

    LEFT JOIN raw.fact_sales s
        ON p.Product_ID = s.Product_ID
       AND s.Order_Status = 'Completed'

    GROUP BY p.Product_ID
),

Product_Totals AS (
    SELECT
        COUNT(*) AS Total_Products,
        SUM(Completed_Orders) AS Completed_Orders,
        SUM(Total_Revenue) AS Total_Revenue,
        SUM(Total_Operating_Profit) AS Total_Operating_Profit,
        SUM(Loss_Making_Orders) AS Loss_Making_Orders

    FROM Product_Summary
),

Source_Totals AS (
    SELECT
        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Total_Revenue,
        SUM(Operating_Profit) AS Total_Operating_Profit,

        SUM(CASE
            WHEN Operating_Profit < 0
            THEN 1 ELSE 0
        END) AS Loss_Making_Orders

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
)

SELECT
    p.Total_Products,
    p.Completed_Orders,
    p.Total_Revenue,
    p.Total_Operating_Profit,
    p.Loss_Making_Orders,

    CASE
        WHEN p.Total_Products = 400
         AND p.Completed_Orders = s.Completed_Orders
         AND ABS(p.Total_Revenue - s.Total_Revenue) <= 0.05
         AND ABS(
             p.Total_Operating_Profit
             - s.Total_Operating_Profit
         ) <= 0.05
         AND p.Loss_Making_Orders = s.Loss_Making_Orders
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Product_Totals p
CROSS JOIN Source_Totals s;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 16A: DISCOUNT IMPACT BY CATEGORY
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Sales_Discounts AS (
    SELECT
        p.Category,
        s.Order_ID,
        s.Net_Revenue,
        s.Discount_Amount,
        s.Operating_Profit,

        CASE
            WHEN s.Discount_Pct = 0
                THEN 'No Discount'
            WHEN s.Discount_Pct < 0.05
                THEN 'Low Discount'
            WHEN s.Discount_Pct < 0.10
                THEN 'Moderate Discount'
            WHEN s.Discount_Pct < 0.15
                THEN 'High Discount'
            ELSE 'Very High Discount'
        END AS Discount_Band

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
)

SELECT
    Category,
    Discount_Band,

    COUNT(*) AS Completed_Orders,

    SUM(Net_Revenue) AS Total_Revenue,
    SUM(Discount_Amount) AS Total_Discount,
    SUM(Operating_Profit) AS Total_Operating_Profit,

    CAST(
        100.0 * SUM(Operating_Profit)
        / NULLIF(SUM(Net_Revenue), 0)
        AS DECIMAL(10,2)
    ) AS Operating_Margin_Pct,

    CAST(
        100.0 * SUM(Discount_Amount)
        / NULLIF(
            SUM(Net_Revenue) + SUM(Discount_Amount), 0
        )
        AS DECIMAL(10,2)
    ) AS Weighted_Discount_Pct,

    CAST(
        100.0 * SUM(CASE
            WHEN Operating_Profit < 0 THEN 1
            ELSE 0
        END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Loss_Making_Order_Pct

FROM Sales_Discounts

GROUP BY
    Category,
    Discount_Band

ORDER BY
    Category,
    CASE Discount_Band
        WHEN 'No Discount' THEN 1
        WHEN 'Low Discount' THEN 2
        WHEN 'Moderate Discount' THEN 3
        WHEN 'High Discount' THEN 4
        ELSE 5
    END;
GO









USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 16B: DISCOUNT SENSITIVITY ANALYSIS
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Discount_Base AS (
    SELECT
        p.Category,
        s.Order_ID,
        s.Net_Revenue,
        s.Operating_Profit,

        CASE
            WHEN s.Discount_Pct = 0 THEN 1
            WHEN s.Discount_Pct < 0.05 THEN 2
            WHEN s.Discount_Pct < 0.10 THEN 3
            WHEN s.Discount_Pct < 0.15 THEN 4
            ELSE 5
        END AS Discount_Level

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
),

Band_Performance AS (
    SELECT
        Category,
        Discount_Level,

        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Total_Revenue,
        SUM(Operating_Profit) AS Total_Operating_Profit,

        100.0 * SUM(Operating_Profit)
        / NULLIF(SUM(Net_Revenue), 0)
            AS Operating_Margin_Pct,

        100.0 * SUM(CASE
            WHEN Operating_Profit < 0 THEN 1
            ELSE 0
        END)
        / NULLIF(COUNT(*), 0)
            AS Loss_Making_Order_Pct

    FROM Discount_Base

    GROUP BY Category, Discount_Level
),

Sensitivity_Analysis AS (
    SELECT
        *,

        LAG(Operating_Margin_Pct) OVER (
            PARTITION BY Category
            ORDER BY Discount_Level
        ) AS Previous_Band_Margin_Pct,

        LAG(Loss_Making_Order_Pct) OVER (
            PARTITION BY Category
            ORDER BY Discount_Level
        ) AS Previous_Band_Loss_Rate_Pct

    FROM Band_Performance
)

SELECT
    Category,

    CASE Discount_Level
        WHEN 1 THEN 'No Discount'
        WHEN 2 THEN 'Low Discount'
        WHEN 3 THEN 'Moderate Discount'
        WHEN 4 THEN 'High Discount'
        ELSE 'Very High Discount'
    END AS Discount_Band,

    Completed_Orders,

    CAST(Operating_Margin_Pct AS DECIMAL(10,2))
        AS Operating_Margin_Pct,

    CAST(
        Operating_Margin_Pct - Previous_Band_Margin_Pct
        AS DECIMAL(10,2)
    ) AS Margin_Change_From_Previous_PP,

    CAST(Loss_Making_Order_Pct AS DECIMAL(10,2))
        AS Loss_Making_Order_Pct,

    CAST(
        Loss_Making_Order_Pct - Previous_Band_Loss_Rate_Pct
        AS DECIMAL(10,2)
    ) AS Loss_Rate_Change_From_Previous_PP,

    DENSE_RANK() OVER (
        PARTITION BY Discount_Level
        ORDER BY Operating_Margin_Pct ASC
    ) AS Margin_Risk_Rank_Within_Band

FROM Sensitivity_Analysis

ORDER BY Category, Discount_Level;
GO











USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 16C: HIGH-DISCOUNT LOSS-MAKING PRODUCTS
-- DISCOUNT >= 15%, COMPLETED ORDERS ONLY
-- =====================================================

WITH High_Discount_Sales AS (
    SELECT
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory,
        s.Order_ID,
        s.Net_Revenue,
        s.Discount_Amount,
        s.Operating_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
      AND s.Discount_Pct >= 0.15
),

Product_Risk AS (
    SELECT
        Product_ID,
        Product_Name,
        Category,
        Subcategory,

        COUNT(*) AS High_Discount_Orders,

        SUM(CASE
            WHEN Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders,

        SUM(Net_Revenue) AS High_Discount_Revenue,

        SUM(Discount_Amount) AS Total_Discount,

        SUM(Operating_Profit) AS Net_Operating_Profit,

        SUM(CASE
            WHEN Operating_Profit < 0
            THEN Operating_Profit
            ELSE 0
        END) AS Total_Operating_Loss

    FROM High_Discount_Sales

    GROUP BY
        Product_ID,
        Product_Name,
        Category,
        Subcategory
),

Risk_Metrics AS (
    SELECT
        *,

        100.0 * Loss_Making_Orders
        / NULLIF(High_Discount_Orders, 0)
            AS Loss_Making_Order_Pct,

        100.0 * Net_Operating_Profit
        / NULLIF(High_Discount_Revenue, 0)
            AS Operating_Margin_Pct

    FROM Product_Risk

    WHERE Loss_Making_Orders > 0
)

SELECT TOP (20)
    DENSE_RANK() OVER (
        ORDER BY Total_Operating_Loss ASC
    ) AS Loss_Exposure_Rank,

    Product_ID,
    Product_Name,
    Category,
    Subcategory,

    High_Discount_Orders,
    Loss_Making_Orders,

    CAST(Loss_Making_Order_Pct AS DECIMAL(10,2))
        AS Loss_Making_Order_Pct,

    High_Discount_Revenue,
    Total_Discount,
    Net_Operating_Profit,
    Total_Operating_Loss,

    CAST(Operating_Margin_Pct AS DECIMAL(10,2))
        AS Operating_Margin_Pct

FROM Risk_Metrics

ORDER BY Total_Operating_Loss ASC, Product_ID;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 16D: DISCOUNT THRESHOLD RISK ANALYSIS
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Discount_Base AS (
    SELECT
        s.Order_ID,
        s.Net_Revenue,
        s.Discount_Amount,
        s.Operating_Profit,

        CASE
            WHEN s.Discount_Pct < 0.05 THEN 'Below 5%'
            WHEN s.Discount_Pct < 0.10 THEN '5% - Below 10%'
            WHEN s.Discount_Pct < 0.15 THEN '10% - Below 15%'
            WHEN s.Discount_Pct < 0.20 THEN '15% - Below 20%'
            ELSE '20% and Above'
        END AS Discount_Range,

        CASE
            WHEN s.Discount_Pct < 0.05 THEN 1
            WHEN s.Discount_Pct < 0.10 THEN 2
            WHEN s.Discount_Pct < 0.15 THEN 3
            WHEN s.Discount_Pct < 0.20 THEN 4
            ELSE 5
        END AS Discount_Order

    FROM raw.fact_sales s

    WHERE s.Order_Status = 'Completed'
),

Discount_Risk AS (
    SELECT
        Discount_Range,
        Discount_Order,

        COUNT(*) AS Completed_Orders,

        SUM(Net_Revenue) AS Total_Revenue,

        SUM(Operating_Profit) AS Total_Operating_Profit,

        SUM(CASE
            WHEN Operating_Profit < 0 THEN 1
            ELSE 0
        END) AS Loss_Making_Orders,

        SUM(CASE
            WHEN Operating_Profit < 0
            THEN Operating_Profit
            ELSE 0
        END) AS Total_Operating_Loss

    FROM Discount_Base

    GROUP BY
        Discount_Range,
        Discount_Order
),

Risk_Metrics AS (
    SELECT
        *,

        100.0 * Loss_Making_Orders
        / NULLIF(Completed_Orders, 0)
            AS Loss_Making_Order_Pct,

        100.0 * Total_Operating_Profit
        / NULLIF(Total_Revenue, 0)
            AS Operating_Margin_Pct,

        100.0 * ABS(Total_Operating_Loss)
        / NULLIF(
            SUM(ABS(Total_Operating_Loss)) OVER (), 0
        ) AS Company_Loss_Exposure_Pct

    FROM Discount_Risk
)

SELECT
    Discount_Range,
    Completed_Orders,
    Loss_Making_Orders,

    CAST(Loss_Making_Order_Pct AS DECIMAL(10,2))
        AS Loss_Making_Order_Pct,

    Total_Revenue,
    Total_Operating_Profit,
    Total_Operating_Loss,

    CAST(Operating_Margin_Pct AS DECIMAL(10,2))
        AS Operating_Margin_Pct,

    CAST(Company_Loss_Exposure_Pct AS DECIMAL(10,2))
        AS Company_Loss_Exposure_Pct,

    DENSE_RANK() OVER (
        ORDER BY Loss_Making_Order_Pct DESC
    ) AS Loss_Risk_Rank

FROM Risk_Metrics

ORDER BY Discount_Order;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 16E: DISCOUNT CAP SCENARIO
-- MAXIMUM DISCOUNT: 20%
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Sales_Base AS (
    SELECT
        Order_ID,
        Gross_Sales,
        Discount_Amount,
        Net_Revenue,
        Operating_Profit,

        CASE
            WHEN Gross_Sales > 0
            THEN Discount_Amount / Gross_Sales
            ELSE NULL
        END AS Effective_Discount_Rate

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'
),

Scenario AS (
    SELECT
        *,

        CASE
            WHEN Effective_Discount_Rate > 0.20
            THEN Gross_Sales * 0.20
            ELSE Discount_Amount
        END AS Scenario_Discount,

        CASE
            WHEN Effective_Discount_Rate > 0.20
            THEN 1 ELSE 0
        END AS Affected_Order_Flag

    FROM Sales_Base
),

Scenario_Impact AS (
    SELECT
        *,

        Discount_Amount - Scenario_Discount
            AS Potential_Revenue_Recovery,

        Net_Revenue
            + (Discount_Amount - Scenario_Discount)
            AS Scenario_Revenue,

        Operating_Profit
            + (Discount_Amount - Scenario_Discount)
            AS Scenario_Operating_Profit

    FROM Scenario
)

SELECT
    COUNT(*) AS Completed_Orders,

    SUM(Affected_Order_Flag) AS Affected_Orders,

    CAST(
        100.0 * SUM(Affected_Order_Flag)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Affected_Order_Pct,

    SUM(Net_Revenue) AS Current_Revenue,

    CAST(
        SUM(Scenario_Revenue)
        AS DECIMAL(18,2)
    ) AS Scenario_Revenue,

    CAST(
        SUM(Potential_Revenue_Recovery)
        AS DECIMAL(18,2)
    ) AS Potential_Revenue_Recovery,

    SUM(Operating_Profit) AS Current_Operating_Profit,

    CAST(
        SUM(Scenario_Operating_Profit)
        AS DECIMAL(18,2)
    ) AS Scenario_Operating_Profit,

    CAST(
        100.0 * SUM(Potential_Revenue_Recovery)
        / NULLIF(SUM(Operating_Profit), 0)
        AS DECIMAL(10,2)
    ) AS Potential_Profit_Uplift_Pct

FROM Scenario_Impact;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 16F: DISCOUNT CAP IMPACT BY CATEGORY
-- MAXIMUM EFFECTIVE DISCOUNT: 20%
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Sales_Base AS (
    SELECT
        p.Category,
        s.Order_ID,
        s.Gross_Sales,
        s.Discount_Amount,
        s.Net_Revenue,
        s.Operating_Profit,

        CASE
            WHEN s.Gross_Sales > 0
            THEN s.Discount_Amount
                 / NULLIF(s.Gross_Sales, 0)
            ELSE NULL
        END AS Effective_Discount_Rate

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
),

Scenario AS (
    SELECT
        *,

        CASE
            WHEN Effective_Discount_Rate > 0.20
            THEN Gross_Sales * 0.20
            ELSE Discount_Amount
        END AS Scenario_Discount,

        CASE
            WHEN Effective_Discount_Rate > 0.20
            THEN 1 ELSE 0
        END AS Affected_Order_Flag

    FROM Sales_Base
),

Category_Impact AS (
    SELECT
        Category,

        COUNT(*) AS Completed_Orders,

        SUM(Affected_Order_Flag)
            AS Affected_Orders,

        SUM(Net_Revenue) AS Current_Revenue,

        SUM(Operating_Profit)
            AS Current_Operating_Profit,

        SUM(Discount_Amount - Scenario_Discount)
            AS Potential_Profit_Improvement

    FROM Scenario

    GROUP BY Category
)

SELECT
    Category,
    Completed_Orders,
    Affected_Orders,

    CAST(
        100.0 * Affected_Orders
        / NULLIF(Completed_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Affected_Order_Pct,

    Current_Revenue,
    Current_Operating_Profit,

    CAST(
        Potential_Profit_Improvement
        AS DECIMAL(18,2)
    ) AS Potential_Profit_Improvement,

    CAST(
        Current_Operating_Profit
        + Potential_Profit_Improvement
        AS DECIMAL(18,2)
    ) AS Scenario_Operating_Profit,

    CAST(
        100.0 * Potential_Profit_Improvement
        / NULLIF(Current_Operating_Profit, 0)
        AS DECIMAL(10,2)
    ) AS Category_Profit_Uplift_Pct,

    CAST(
        100.0 * Potential_Profit_Improvement
        / NULLIF(
            SUM(Potential_Profit_Improvement) OVER (), 0
        )
        AS DECIMAL(10,2)
    ) AS Improvement_Contribution_Pct,

    DENSE_RANK() OVER (
        ORDER BY Potential_Profit_Improvement DESC
    ) AS Improvement_Rank

FROM Category_Impact

ORDER BY Improvement_Rank, Category;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 16G: LOSS-MAKING ORDERS BEFORE VS AFTER
-- SCENARIO: MAXIMUM EFFECTIVE DISCOUNT 20%
-- COMPLETED ORDERS ONLY
-- =====================================================

WITH Sales_Base AS (
    SELECT
        s.Order_ID,
        p.Category,
        s.Gross_Sales,
        s.Discount_Amount,
        s.Operating_Profit,

        CASE
            WHEN s.Gross_Sales > 0
            THEN s.Discount_Amount
                 / NULLIF(s.Gross_Sales, 0)
            ELSE NULL
        END AS Effective_Discount_Rate

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status = 'Completed'
),

Scenario AS (
    SELECT
        Order_ID,
        Category,
        Operating_Profit,

        CASE
            WHEN Effective_Discount_Rate > 0.20
            THEN Operating_Profit
                 + Discount_Amount
                 - Gross_Sales * 0.20
            ELSE Operating_Profit
        END AS Scenario_Operating_Profit

    FROM Sales_Base
)

SELECT
    Category,

    COUNT(*) AS Completed_Orders,

    SUM(CASE
        WHEN Operating_Profit < 0 THEN 1
        ELSE 0
    END) AS Current_Loss_Making_Orders,

    SUM(CASE
        WHEN Scenario_Operating_Profit < 0 THEN 1
        ELSE 0
    END) AS Scenario_Loss_Making_Orders,

    SUM(CASE
        WHEN Operating_Profit < 0
         AND Scenario_Operating_Profit >= 0
        THEN 1 ELSE 0
    END) AS Orders_Recovered_From_Loss,

    CAST(
        100.0 * SUM(CASE
            WHEN Operating_Profit < 0
             AND Scenario_Operating_Profit >= 0
            THEN 1 ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN Operating_Profit < 0 THEN 1
                ELSE 0
            END), 0
        )
        AS DECIMAL(10,2)
    ) AS Loss_Order_Recovery_Pct,

    SUM(CASE
        WHEN Operating_Profit < 0
        THEN Operating_Profit
        ELSE 0
    END) AS Current_Operating_Loss,

    SUM(CASE
        WHEN Scenario_Operating_Profit < 0
        THEN Scenario_Operating_Profit
        ELSE 0
    END) AS Scenario_Operating_Loss

FROM Scenario

GROUP BY Category

ORDER BY Orders_Recovered_From_Loss DESC;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 16H: FINAL DISCOUNT SCENARIO VALIDATION
-- MAXIMUM EFFECTIVE DISCOUNT: 20%
-- =====================================================

WITH Sales_Base AS (
    SELECT
        Order_ID,
        Gross_Sales,
        Discount_Amount,
        Net_Revenue,
        Operating_Profit,

        CASE
            WHEN Gross_Sales > 0
             AND Discount_Amount > Gross_Sales * 0.20
            THEN Discount_Amount - Gross_Sales * 0.20
            ELSE 0
        END AS Potential_Improvement

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
),

Scenario AS (
    SELECT
        *,
        Net_Revenue + Potential_Improvement
            AS Scenario_Revenue,

        Operating_Profit + Potential_Improvement
            AS Scenario_Operating_Profit

    FROM Sales_Base
),

Validation AS (
    SELECT
        COUNT(*) AS Completed_Orders,

        SUM(CASE
            WHEN Potential_Improvement > 0
            THEN 1 ELSE 0
        END) AS Affected_Orders,

        SUM(Net_Revenue) AS Current_Revenue,

        SUM(Operating_Profit) AS Current_Operating_Profit,

        SUM(Potential_Improvement)
            AS Potential_Profit_Improvement,

        SUM(Scenario_Revenue) AS Scenario_Revenue,

        SUM(Scenario_Operating_Profit)
            AS Scenario_Operating_Profit,

        SUM(CASE
            WHEN Operating_Profit < 0
            THEN 1 ELSE 0
        END) AS Current_Loss_Making_Orders,

        SUM(CASE
            WHEN Scenario_Operating_Profit < 0
            THEN 1 ELSE 0
        END) AS Scenario_Loss_Making_Orders,

        SUM(CASE
            WHEN Scenario_Operating_Profit < Operating_Profit
            THEN 1 ELSE 0
        END) AS Orders_With_Profit_Decrease

    FROM Scenario
)

SELECT
    Completed_Orders,
    Affected_Orders,

    CAST(Current_Revenue AS DECIMAL(18,2))
        AS Current_Revenue,

    CAST(Current_Operating_Profit AS DECIMAL(18,2))
        AS Current_Operating_Profit,

    CAST(Potential_Profit_Improvement AS DECIMAL(18,2))
        AS Potential_Profit_Improvement,

    CAST(Scenario_Revenue AS DECIMAL(18,2))
        AS Scenario_Revenue,

    CAST(Scenario_Operating_Profit AS DECIMAL(18,2))
        AS Scenario_Operating_Profit,

    Current_Loss_Making_Orders,
    Scenario_Loss_Making_Orders,
    Orders_With_Profit_Decrease,

    CASE
        WHEN Completed_Orders = 65554
         AND Affected_Orders = 2852
         AND ABS(
             Current_Revenue - 2048039191.72
         ) <= 0.05
         AND ABS(
             Current_Operating_Profit - 496573515.04
         ) <= 0.05
         AND ABS(
             Potential_Profit_Improvement - 4273815.88
         ) <= 0.05
         AND Current_Loss_Making_Orders = 989
         AND Scenario_Loss_Making_Orders = 734
         AND Orders_With_Profit_Decrease = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Validation_Status

FROM Validation;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17A: REVENUE LEAKAGE COMPONENTS
-- CANCELLATIONS, REFUNDS, DISCOUNTS & LOSSES
-- =====================================================

WITH Sales_Summary AS (
    SELECT
        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN 1 ELSE 0
        END) AS Completed_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Revenue,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN Net_Revenue ELSE 0
        END) AS Completed_Revenue,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN Discount_Amount ELSE 0
        END) AS Completed_Discount_Amount,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN Operating_Profit ELSE 0
        END) AS Completed_Operating_Profit,

        SUM(CASE
            WHEN Order_Status = 'Completed'
             AND Operating_Profit < 0
            THEN Operating_Profit ELSE 0
        END) AS Loss_Making_Order_Profit

    FROM raw.fact_sales
),

Refund_Summary AS (
    SELECT
        COUNT(*) AS Completed_Returns,

        COALESCE(SUM(r.Refund_Amount), 0)
            AS Completed_Order_Refunds

    FROM raw.fact_returns r

    INNER JOIN raw.fact_sales s
        ON r.Order_ID = s.Order_ID

    WHERE s.Order_Status = 'Completed'
      AND r.Return_Date <= '2026-10-14'
)

SELECT
    s.Total_Orders,
    s.Completed_Orders,
    s.Cancelled_Orders,

    s.Cancelled_Recorded_Revenue,
    s.Completed_Revenue,
    s.Completed_Discount_Amount,

    r.Completed_Returns,
    r.Completed_Order_Refunds,

    CAST(
        s.Completed_Revenue - r.Completed_Order_Refunds
        AS DECIMAL(18,2)
    ) AS Revenue_After_Refunds,

    s.Completed_Operating_Profit,
    s.Loss_Making_Order_Profit,

    CAST(
        100.0 * r.Completed_Order_Refunds
        / NULLIF(s.Completed_Revenue, 0)
        AS DECIMAL(10,2)
    ) AS Refund_To_Revenue_Pct,

    CAST(
        100.0 * s.Cancelled_Orders
        / NULLIF(s.Total_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Cancellation_Rate_Pct

FROM Sales_Summary s
CROSS JOIN Refund_Summary r;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17B: CANCELLATION RISK BY CHANNEL & CATEGORY
-- INCLUDE COMPLETED AND CANCELLED ORDERS
-- =====================================================

WITH Cancellation_Base AS (
    SELECT
        p.Category,
        s.Sales_Channel,
        s.Order_ID,
        s.Order_Status,
        s.Net_Revenue

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status IN ('Completed', 'Cancelled')
),

Cancellation_Summary AS (
    SELECT
        Category,
        Sales_Channel,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN 1 ELSE 0
        END) AS Completed_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Value,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN Net_Revenue ELSE 0
        END) AS Completed_Revenue

    FROM Cancellation_Base

    GROUP BY Category, Sales_Channel
),

Risk_Metrics AS (
    SELECT
        *,

        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
            AS Cancellation_Rate_Pct,

        100.0 * Cancelled_Recorded_Value
        / NULLIF(
            SUM(Cancelled_Recorded_Value) OVER (), 0
        ) AS Cancelled_Value_Contribution_Pct

    FROM Cancellation_Summary
)

SELECT
    Category,
    Sales_Channel,

    Total_Orders,
    Completed_Orders,
    Cancelled_Orders,

    CAST(Cancellation_Rate_Pct AS DECIMAL(10,2))
        AS Cancellation_Rate_Pct,

    Cancelled_Recorded_Value,
    Completed_Revenue,

    CAST(
        Cancelled_Value_Contribution_Pct
        AS DECIMAL(10,2)
    ) AS Cancelled_Value_Contribution_Pct,

    DENSE_RANK() OVER (
        ORDER BY Cancellation_Rate_Pct DESC
    ) AS Cancellation_Risk_Rank,

    DENSE_RANK() OVER (
        ORDER BY Cancelled_Recorded_Value DESC
    ) AS Cancelled_Value_Rank

FROM Risk_Metrics

ORDER BY Cancellation_Risk_Rank, Category, Sales_Channel;
GO





USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17C: MONTHLY CANCELLATION TREND ANALYSIS
-- MONTH-OVER-MONTH & YEAR-OVER-YEAR
-- =====================================================

WITH Monthly_Orders AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Order_Month,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN 1 ELSE 0
        END) AS Completed_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Value

    FROM raw.fact_sales

    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
),

Monthly_Rates AS (
    SELECT
        *,

        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
            AS Cancellation_Rate_Pct

    FROM Monthly_Orders
),

Trend_Analysis AS (
    SELECT
        *,

        LAG(Cancellation_Rate_Pct, 1) OVER (
            ORDER BY Order_Month
        ) AS Previous_Month_Rate,

        LAG(Cancellation_Rate_Pct, 12) OVER (
            ORDER BY Order_Month
        ) AS Previous_Year_Rate

    FROM Monthly_Rates
)

SELECT
    Order_Month,
    Total_Orders,
    Completed_Orders,
    Cancelled_Orders,

    CAST(Cancellation_Rate_Pct AS DECIMAL(10,2))
        AS Cancellation_Rate_Pct,

    CAST(
        Cancellation_Rate_Pct - Previous_Month_Rate
        AS DECIMAL(10,2)
    ) AS Cancellation_MoM_Change_PP,

    CAST(
        Cancellation_Rate_Pct - Previous_Year_Rate
        AS DECIMAL(10,2)
    ) AS Cancellation_YoY_Change_PP,

    Cancelled_Recorded_Value,

    CASE
        WHEN Previous_Year_Rate IS NULL
        THEN 'No Prior-Year Comparison'
        WHEN Cancellation_Rate_Pct > Previous_Year_Rate
        THEN 'Cancellation Rate Increased'
        WHEN Cancellation_Rate_Pct < Previous_Year_Rate
        THEN 'Cancellation Rate Decreased'
        ELSE 'No Change'
    END AS Cancellation_YoY_Trend

FROM Trend_Analysis

ORDER BY Order_Month;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17D: CANCELLATION RISK BY SEGMENT & REGION
-- ALL RECORDED ORDERS
-- =====================================================

WITH Cancellation_Base AS (
    SELECT
        c.Segment,
        r.Region,
        r.State,
        r.City,
        s.Order_ID,
        s.Order_Status,
        s.Net_Revenue

    FROM raw.fact_sales s

    INNER JOIN raw.dim_customers c
        ON s.Customer_ID = c.Customer_ID

    INNER JOIN raw.dim_regions r
        ON s.Region_ID = r.Region_ID

    WHERE s.Order_Status IN ('Completed', 'Cancelled')
),

Cancellation_Summary AS (
    SELECT
        Segment,
        Region,
        State,
        City,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN Order_Status = 'Cancelled'
            THEN Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Value,

        SUM(CASE
            WHEN Order_Status = 'Completed'
            THEN Net_Revenue ELSE 0
        END) AS Completed_Revenue

    FROM Cancellation_Base

    GROUP BY
        Segment,
        Region,
        State,
        City
),

Risk_Metrics AS (
    SELECT
        *,

        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
            AS Cancellation_Rate_Pct,

        100.0 * Cancelled_Recorded_Value
        / NULLIF(
            SUM(Cancelled_Recorded_Value) OVER (), 0
        ) AS Cancelled_Value_Share_Pct

    FROM Cancellation_Summary
)

SELECT
    Segment,
    Region,
    State,
    City,

    Total_Orders,
    Cancelled_Orders,

    CAST(Cancellation_Rate_Pct AS DECIMAL(10,2))
        AS Cancellation_Rate_Pct,

    Cancelled_Recorded_Value,
    Completed_Revenue,

    CAST(Cancelled_Value_Share_Pct AS DECIMAL(10,2))
        AS Cancelled_Value_Share_Pct,

    DENSE_RANK() OVER (
        PARTITION BY Segment
        ORDER BY Cancellation_Rate_Pct DESC
    ) AS Risk_Rank_Within_Segment,

    DENSE_RANK() OVER (
        ORDER BY Cancelled_Recorded_Value DESC
    ) AS Company_Cancelled_Value_Rank

FROM Risk_Metrics

ORDER BY
    Company_Cancelled_Value_Rank,
    Segment,
    Region;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17E: CANCELLATION CONCENTRATION ANALYSIS
-- LOCATION-LEVEL PARETO
-- =====================================================

WITH Location_Summary AS (
    SELECT
        r.Region_ID,
        r.Region,
        r.State,
        r.City,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN s.Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Value

    FROM raw.fact_sales s

    INNER JOIN raw.dim_regions r
        ON s.Region_ID = r.Region_ID

    WHERE s.Order_Status IN ('Completed', 'Cancelled')

    GROUP BY
        r.Region_ID,
        r.Region,
        r.State,
        r.City
),

Ranked_Locations AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY Cancelled_Recorded_Value DESC,
                     Region_ID
        ) AS Exposure_Rank,

        SUM(Cancelled_Recorded_Value) OVER (
            ORDER BY Cancelled_Recorded_Value DESC,
                     Region_ID
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) AS Cumulative_Cancelled_Value,

        SUM(Cancelled_Recorded_Value) OVER ()
            AS Company_Cancelled_Value

    FROM Location_Summary
)

SELECT
    Exposure_Rank,
    Region_ID,
    Region,
    State,
    City,

    Total_Orders,
    Cancelled_Orders,

    CAST(
        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
        AS DECIMAL(10,2)
    ) AS Cancellation_Rate_Pct,

    Cancelled_Recorded_Value,

    CAST(
        100.0 * Cancelled_Recorded_Value
        / NULLIF(Company_Cancelled_Value, 0)
        AS DECIMAL(10,2)
    ) AS Location_Exposure_Share_Pct,

    CAST(
        100.0 * Cumulative_Cancelled_Value
        / NULLIF(Company_Cancelled_Value, 0)
        AS DECIMAL(10,2)
    ) AS Cumulative_Exposure_Pct,

    CASE
        WHEN Cumulative_Cancelled_Value
             - Cancelled_Recorded_Value
             < Company_Cancelled_Value * 0.80
        THEN 'Priority 80% Exposure'
        ELSE 'Remaining Exposure'
    END AS Pareto_Priority

FROM Ranked_Locations

ORDER BY Exposure_Rank;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17F: CANCELLATION IMPACT BY PRODUCT CATEGORY
-- COMPLETED + CANCELLED ORDERS
-- =====================================================

WITH Category_Summary AS (
    SELECT
        p.Category,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN 1 ELSE 0
        END) AS Completed_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN s.Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Value,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN s.Net_Revenue ELSE 0
        END) AS Completed_Revenue,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN s.Operating_Profit ELSE 0
        END) AS Completed_Operating_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status IN ('Completed', 'Cancelled')

    GROUP BY p.Category
),

Category_Metrics AS (
    SELECT
        *,

        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
            AS Cancellation_Rate_Pct,

        100.0 * Cancelled_Recorded_Value
        / NULLIF(
            SUM(Cancelled_Recorded_Value) OVER (), 0
        ) AS Cancelled_Value_Share_Pct,

        100.0 * Completed_Operating_Profit
        / NULLIF(Completed_Revenue, 0)
            AS Operating_Margin_Pct

    FROM Category_Summary
)

SELECT
    Category,

    Total_Orders,
    Completed_Orders,
    Cancelled_Orders,

    CAST(Cancellation_Rate_Pct AS DECIMAL(10,2))
        AS Cancellation_Rate_Pct,

    Cancelled_Recorded_Value,

    CAST(Cancelled_Value_Share_Pct AS DECIMAL(10,2))
        AS Cancelled_Value_Share_Pct,

    Completed_Revenue,
    Completed_Operating_Profit,

    CAST(Operating_Margin_Pct AS DECIMAL(10,2))
        AS Operating_Margin_Pct,

    DENSE_RANK() OVER (
        ORDER BY Cancelled_Recorded_Value DESC
    ) AS Cancellation_Exposure_Rank

FROM Category_Metrics

ORDER BY Cancellation_Exposure_Rank;
GO





USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17G: HIGH-VALUE CANCELLATION RISK BY PRODUCT
-- ALL RECORDED ORDERS
-- =====================================================

WITH Product_Summary AS (
    SELECT
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN 1 ELSE 0
        END) AS Completed_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN s.Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Value,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN s.Net_Revenue ELSE 0
        END) AS Completed_Revenue

    FROM raw.fact_sales s

    INNER JOIN raw.dim_products p
        ON s.Product_ID = p.Product_ID

    WHERE s.Order_Status IN ('Completed', 'Cancelled')

    GROUP BY
        p.Product_ID,
        p.Product_Name,
        p.Category,
        p.Subcategory
),

Product_Risk AS (
    SELECT
        *,

        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
            AS Cancellation_Rate_Pct,

        100.0 * Cancelled_Recorded_Value
        / NULLIF(
            SUM(Cancelled_Recorded_Value) OVER (), 0
        ) AS Company_Cancelled_Value_Share_Pct

    FROM Product_Summary
),

Ranked_Products AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY Cancelled_Recorded_Value DESC,
                     Product_ID
        ) AS Exposure_Rank,

        DENSE_RANK() OVER (
            ORDER BY Cancellation_Rate_Pct DESC
        ) AS Cancellation_Rate_Rank

    FROM Product_Risk
)

SELECT
    Exposure_Rank,
    Product_ID,
    Product_Name,
    Category,
    Subcategory,

    Total_Orders,
    Completed_Orders,
    Cancelled_Orders,

    CAST(Cancellation_Rate_Pct AS DECIMAL(10,2))
        AS Cancellation_Rate_Pct,

    Cancelled_Recorded_Value,
    Completed_Revenue,

    CAST(
        Company_Cancelled_Value_Share_Pct
        AS DECIMAL(10,2)
    ) AS Company_Cancelled_Value_Share_Pct,

    Cancellation_Rate_Rank

FROM Ranked_Products

WHERE Exposure_Rank <= 20

ORDER BY Exposure_Rank;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17H: SALESPERSON CANCELLATION RISK
-- ALL RECORDED ORDERS
-- =====================================================

WITH Salesperson_Summary AS (
    SELECT
        sp.Salesperson_ID,
        sp.Salesperson_Name,
        sp.Team,
        sp.Experience_Years,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN 1 ELSE 0
        END) AS Completed_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN s.Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Value,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN s.Net_Revenue ELSE 0
        END) AS Completed_Revenue

    FROM raw.fact_sales s

    INNER JOIN raw.dim_salespersons sp
        ON s.Salesperson_ID = sp.Salesperson_ID

    WHERE s.Order_Status IN ('Completed', 'Cancelled')

    GROUP BY
        sp.Salesperson_ID,
        sp.Salesperson_Name,
        sp.Team,
        sp.Experience_Years
),

Risk_Metrics AS (
    SELECT
        *,

        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
            AS Cancellation_Rate_Pct,

        100.0 * Cancelled_Recorded_Value
        / NULLIF(
            SUM(Cancelled_Recorded_Value) OVER (), 0
        ) AS Company_Cancelled_Value_Share_Pct

    FROM Salesperson_Summary
),

Ranked_Salespersons AS (
    SELECT
        *,

        DENSE_RANK() OVER (
            ORDER BY Cancellation_Rate_Pct DESC
        ) AS Company_Cancellation_Risk_Rank,

        DENSE_RANK() OVER (
            PARTITION BY Team
            ORDER BY Cancellation_Rate_Pct DESC
        ) AS Team_Cancellation_Risk_Rank,

        DENSE_RANK() OVER (
            ORDER BY Cancelled_Recorded_Value DESC
        ) AS Cancelled_Value_Rank

    FROM Risk_Metrics
)

SELECT TOP (20)
    Salesperson_ID,
    Salesperson_Name,
    Team,
    Experience_Years,

    Total_Orders,
    Completed_Orders,
    Cancelled_Orders,

    CAST(Cancellation_Rate_Pct AS DECIMAL(10,2))
        AS Cancellation_Rate_Pct,

    Cancelled_Recorded_Value,
    Completed_Revenue,

    CAST(
        Company_Cancelled_Value_Share_Pct
        AS DECIMAL(10,2)
    ) AS Company_Cancelled_Value_Share_Pct,

    Company_Cancellation_Risk_Rank,
    Team_Cancellation_Risk_Rank,
    Cancelled_Value_Rank

FROM Ranked_Salespersons

ORDER BY
    Company_Cancellation_Risk_Rank,
    Salesperson_ID;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17I: SALES TEAM CANCELLATION PERFORMANCE
-- ALL RECORDED ORDERS
-- =====================================================

WITH Team_Summary AS (
    SELECT
        sp.Team,

        COUNT(DISTINCT sp.Salesperson_ID)
            AS Active_Salespersons,

        COUNT(*) AS Total_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN 1 ELSE 0
        END) AS Completed_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN 1 ELSE 0
        END) AS Cancelled_Orders,

        SUM(CASE
            WHEN s.Order_Status = 'Cancelled'
            THEN s.Net_Revenue ELSE 0
        END) AS Cancelled_Recorded_Value,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN s.Net_Revenue ELSE 0
        END) AS Completed_Revenue,

        SUM(CASE
            WHEN s.Order_Status = 'Completed'
            THEN s.Operating_Profit ELSE 0
        END) AS Completed_Operating_Profit

    FROM raw.fact_sales s

    INNER JOIN raw.dim_salespersons sp
        ON s.Salesperson_ID = sp.Salesperson_ID

    WHERE s.Order_Status IN ('Completed', 'Cancelled')

    GROUP BY sp.Team
),

Team_Metrics AS (
    SELECT
        *,

        100.0 * Cancelled_Orders
        / NULLIF(Total_Orders, 0)
            AS Cancellation_Rate_Pct,

        100.0 * Cancelled_Recorded_Value
        / NULLIF(
            SUM(Cancelled_Recorded_Value) OVER (), 0
        ) AS Cancelled_Value_Share_Pct,

        100.0 * Completed_Operating_Profit
        / NULLIF(Completed_Revenue, 0)
            AS Operating_Margin_Pct,

        1.0 * Cancelled_Orders
        / NULLIF(Active_Salespersons, 0)
            AS Cancelled_Orders_Per_Salesperson

    FROM Team_Summary
)

SELECT
    Team,
    Active_Salespersons,
    Total_Orders,
    Completed_Orders,
    Cancelled_Orders,

    CAST(Cancellation_Rate_Pct AS DECIMAL(10,2))
        AS Cancellation_Rate_Pct,

    Cancelled_Recorded_Value,

    CAST(Cancelled_Value_Share_Pct AS DECIMAL(10,2))
        AS Cancelled_Value_Share_Pct,

    CAST(
        Cancelled_Orders_Per_Salesperson
        AS DECIMAL(10,2)
    ) AS Cancelled_Orders_Per_Salesperson,

    Completed_Revenue,
    Completed_Operating_Profit,

    CAST(Operating_Margin_Pct AS DECIMAL(10,2))
        AS Operating_Margin_Pct,

    DENSE_RANK() OVER (
        ORDER BY Cancellation_Rate_Pct DESC
    ) AS Cancellation_Risk_Rank,

    DENSE_RANK() OVER (
        ORDER BY Cancelled_Recorded_Value DESC
    ) AS Cancelled_Value_Rank

FROM Team_Metrics

ORDER BY Cancellation_Risk_Rank;
GO








USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 17J: REVENUE LEAKAGE FINAL RECONCILIATION
-- =====================================================

WITH Sales_Summary AS (
    SELECT
        COUNT(*) AS Total_Orders,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN 1 ELSE 0 END) AS Completed_Orders,

        SUM(CASE WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0 END) AS Cancelled_Orders,

        SUM(CASE WHEN Order_Status = 'Cancelled'
            THEN Net_Revenue ELSE 0 END)
            AS Cancelled_Recorded_Value,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Net_Revenue ELSE 0 END)
            AS Completed_Revenue,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Discount_Amount ELSE 0 END)
            AS Completed_Discount_Amount,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Operating_Profit ELSE 0 END)
            AS Completed_Operating_Profit,

        SUM(CASE WHEN Order_Status = 'Completed'
                  AND Operating_Profit < 0
            THEN 1 ELSE 0 END)
            AS Loss_Making_Orders,

        SUM(CASE WHEN Order_Status = 'Completed'
                  AND Operating_Profit < 0
            THEN Operating_Profit ELSE 0 END)
            AS Total_Operating_Loss

    FROM raw.fact_sales
),

Return_Summary AS (
    SELECT
        COUNT(*) AS Completed_Returns,
        SUM(r.Refund_Amount) AS Completed_Order_Refunds

    FROM raw.fact_returns r

    INNER JOIN raw.fact_sales s
        ON r.Order_ID = s.Order_ID

    WHERE s.Order_Status = 'Completed'
      AND r.Return_Date <= '2026-10-14'
)

SELECT
    s.Total_Orders,
    s.Completed_Orders,
    s.Cancelled_Orders,

    s.Cancelled_Recorded_Value,
    s.Completed_Revenue,
    s.Completed_Discount_Amount,

    r.Completed_Returns,
    r.Completed_Order_Refunds,

    s.Completed_Revenue
        - r.Completed_Order_Refunds
        AS Revenue_After_Refunds,

    s.Completed_Operating_Profit,
    s.Loss_Making_Orders,
    s.Total_Operating_Loss,

    CASE
        WHEN s.Total_Orders = 75000
         AND s.Completed_Orders = 65554
         AND s.Cancelled_Orders = 9446
         AND ABS(s.Cancelled_Recorded_Value
                 - 293395884.65) < 0.05
         AND ABS(s.Completed_Revenue
                 - 2048039191.72) < 0.05
         AND r.Completed_Returns = 2744
         AND ABS(r.Completed_Order_Refunds
                 - 79409325.81) < 0.05
         AND s.Loss_Making_Orders = 989
         AND ABS(s.Completed_Operating_Profit
                 - 496573515.04) < 0.05
        THEN 'PASS'
        ELSE 'REVIEW'
    END AS Validation_Status

FROM Sales_Summary s
CROSS JOIN Return_Summary r;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 18A: MONTHLY REVENUE & PROFIT TARGET ATTAINMENT
-- GRAIN: MONTH + REGION
-- =====================================================

WITH Monthly_Actuals AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,
        Region_ID,

        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Actual_Revenue,
        SUM(Operating_Profit) AS Actual_Profit

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'

    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ),
        Region_ID
),

Target_Comparison AS (
    SELECT
        t.Month_Start,
        t.Region_ID,
        r.Region,
        r.State,
        r.City,

        COALESCE(a.Completed_Orders, 0)
            AS Completed_Orders,

        COALESCE(a.Actual_Revenue, 0)
            AS Actual_Revenue,

        COALESCE(a.Actual_Profit, 0)
            AS Actual_Profit,

        t.Revenue_Target,
        t.Profit_Target

    FROM raw.fact_targets t

    INNER JOIN raw.dim_regions r
        ON t.Region_ID = r.Region_ID

    LEFT JOIN Monthly_Actuals a
        ON t.Month_Start = a.Month_Start
       AND t.Region_ID = a.Region_ID
),

Performance_Metrics AS (
    SELECT
        *,

        Actual_Revenue - Revenue_Target
            AS Revenue_Variance,

        Actual_Profit - Profit_Target
            AS Profit_Variance,

        100.0 * Actual_Revenue
        / NULLIF(Revenue_Target, 0)
            AS Revenue_Attainment_Pct,

        100.0 * Actual_Profit
        / NULLIF(Profit_Target, 0)
            AS Profit_Attainment_Pct

    FROM Target_Comparison
)

SELECT
    Month_Start,
    Region_ID,
    Region,
    State,
    City,
    Completed_Orders,

    Actual_Revenue,
    Revenue_Target,
    Revenue_Variance,

    CAST(Revenue_Attainment_Pct AS DECIMAL(12,2))
        AS Revenue_Attainment_Pct,

    Actual_Profit,
    Profit_Target,
    Profit_Variance,

    CAST(Profit_Attainment_Pct AS DECIMAL(12,2))
        AS Profit_Attainment_Pct,

    CASE
        WHEN Revenue_Attainment_Pct >= 100
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Revenue_Target_Status,

    CASE
        WHEN Profit_Attainment_Pct >= 100
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Profit_Target_Status

FROM Performance_Metrics

ORDER BY Month_Start, Region_ID;
GO






USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 18B: COMPANY-WIDE TARGET PERFORMANCE
-- REPORTING PERIOD: JAN 2023 - SEP 2026
-- =====================================================

WITH Actual_Performance AS (
    SELECT
        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Actual_Revenue,
        SUM(Operating_Profit) AS Actual_Profit
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
),

Target_Performance AS (
    SELECT
        COUNT(*) AS Target_Records,
        COUNT(DISTINCT Month_Start) AS Target_Months,
        COUNT(DISTINCT Region_ID) AS Target_Locations,
        SUM(Revenue_Target) AS Revenue_Target,
        SUM(Profit_Target) AS Profit_Target
    FROM raw.fact_targets
),

Company_Performance AS (
    SELECT
        a.Completed_Orders,
        t.Target_Records,
        t.Target_Months,
        t.Target_Locations,

        a.Actual_Revenue,
        t.Revenue_Target,
        a.Actual_Revenue - t.Revenue_Target
            AS Revenue_Variance,

        100.0 * a.Actual_Revenue
        / NULLIF(t.Revenue_Target, 0)
            AS Revenue_Attainment_Pct,

        a.Actual_Profit,
        t.Profit_Target,
        a.Actual_Profit - t.Profit_Target
            AS Profit_Variance,

        100.0 * a.Actual_Profit
        / NULLIF(t.Profit_Target, 0)
            AS Profit_Attainment_Pct

    FROM Actual_Performance a
    CROSS JOIN Target_Performance t
)

SELECT
    Completed_Orders,
    Target_Records,
    Target_Months,
    Target_Locations,

    Actual_Revenue,
    Revenue_Target,
    Revenue_Variance,

    CAST(
        Revenue_Attainment_Pct AS DECIMAL(12,2)
    ) AS Revenue_Attainment_Pct,

    Actual_Profit,
    Profit_Target,
    Profit_Variance,

    CAST(
        Profit_Attainment_Pct AS DECIMAL(12,2)
    ) AS Profit_Attainment_Pct,

    CASE
        WHEN Actual_Revenue >= Revenue_Target
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Revenue_Target_Status,

    CASE
        WHEN Actual_Profit >= Profit_Target
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Profit_Target_Status,

    CASE
        WHEN Completed_Orders = 65554
         AND Target_Records = 540
         AND Target_Months = 45
         AND Target_Locations = 12
         AND ABS(Actual_Revenue - 2048039191.72) < 0.05
         AND ABS(Actual_Profit - 496573515.04) < 0.05
        THEN 'PASS'
        ELSE 'REVIEW'
    END AS Validation_Status

FROM Company_Performance;
GO




USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 18C: REGIONAL TARGET PERFORMANCE & GAP ANALYSIS
-- GRAIN: REGION_ID
-- =====================================================

WITH Regional_Actuals AS (
    SELECT
        Region_ID,
        COUNT(*) AS Completed_Orders,
        SUM(Net_Revenue) AS Actual_Revenue,
        SUM(Operating_Profit) AS Actual_Profit
    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'
    GROUP BY Region_ID
),

Regional_Targets AS (
    SELECT
        Region_ID,
        COUNT(*) AS Target_Months,
        SUM(Revenue_Target) AS Revenue_Target,
        SUM(Profit_Target) AS Profit_Target
    FROM raw.fact_targets
    GROUP BY Region_ID
),

Regional_Performance AS (
    SELECT
        r.Region_ID,
        r.Region,
        r.State,
        r.City,
        t.Target_Months,

        COALESCE(a.Completed_Orders, 0) AS Completed_Orders,
        COALESCE(a.Actual_Revenue, 0) AS Actual_Revenue,
        t.Revenue_Target,
        COALESCE(a.Actual_Profit, 0) AS Actual_Profit,
        t.Profit_Target,

        COALESCE(a.Actual_Revenue, 0) - t.Revenue_Target
            AS Revenue_Variance,

        COALESCE(a.Actual_Profit, 0) - t.Profit_Target
            AS Profit_Variance

    FROM Regional_Targets t

    INNER JOIN raw.dim_regions r
        ON t.Region_ID = r.Region_ID

    LEFT JOIN Regional_Actuals a
        ON t.Region_ID = a.Region_ID
),

Regional_Metrics AS (
    SELECT
        *,

        100.0 * Actual_Revenue
        / NULLIF(Revenue_Target, 0)
            AS Revenue_Attainment_Pct,

        100.0 * Actual_Profit
        / NULLIF(Profit_Target, 0)
            AS Profit_Attainment_Pct,

        CASE
            WHEN Revenue_Variance < 0
            THEN -Revenue_Variance
            ELSE 0
        END AS Revenue_Shortfall

    FROM Regional_Performance
)

SELECT
    Region_ID,
    Region,
    State,
    City,
    Target_Months,
    Completed_Orders,

    Actual_Revenue,
    Revenue_Target,
    Revenue_Variance,

    CAST(Revenue_Attainment_Pct AS DECIMAL(10,2))
        AS Revenue_Attainment_Pct,

    Actual_Profit,
    Profit_Target,
    Profit_Variance,

    CAST(Profit_Attainment_Pct AS DECIMAL(10,2))
        AS Profit_Attainment_Pct,

    CAST(
        100.0 * Revenue_Shortfall
        / NULLIF(SUM(Revenue_Shortfall) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Shortfall_Share_Pct,

    CASE
        WHEN Revenue_Variance >= 0
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Revenue_Target_Status,

    CASE
        WHEN Profit_Variance >= 0
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Profit_Target_Status,

    DENSE_RANK() OVER (
        ORDER BY Revenue_Shortfall DESC
    ) AS Revenue_Gap_Rank

FROM Regional_Metrics

ORDER BY Revenue_Gap_Rank, Region_ID;
GO







USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 18D: MONTHLY TARGET ATTAINMENT TREND
-- COMPANY-WIDE MONTHLY PERFORMANCE
-- =====================================================

WITH Monthly_Actuals AS (
    SELECT
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        ) AS Month_Start,

        SUM(Net_Revenue) AS Actual_Revenue,
        SUM(Operating_Profit) AS Actual_Profit

    FROM raw.fact_sales
    WHERE Order_Status = 'Completed'

    GROUP BY
        DATEFROMPARTS(
            YEAR(Order_Date),
            MONTH(Order_Date),
            1
        )
),

Monthly_Targets AS (
    SELECT
        Month_Start,
        SUM(Revenue_Target) AS Revenue_Target,
        SUM(Profit_Target) AS Profit_Target

    FROM raw.fact_targets
    GROUP BY Month_Start
),

Monthly_Performance AS (
    SELECT
        t.Month_Start,

        COALESCE(a.Actual_Revenue, 0) AS Actual_Revenue,
        t.Revenue_Target,

        COALESCE(a.Actual_Profit, 0) AS Actual_Profit,
        t.Profit_Target,

        100.0 * COALESCE(a.Actual_Revenue, 0)
        / NULLIF(t.Revenue_Target, 0)
            AS Revenue_Attainment_Pct,

        100.0 * COALESCE(a.Actual_Profit, 0)
        / NULLIF(t.Profit_Target, 0)
            AS Profit_Attainment_Pct

    FROM Monthly_Targets t

    LEFT JOIN Monthly_Actuals a
        ON t.Month_Start = a.Month_Start
),

Monthly_Trends AS (
    SELECT
        *,

        LAG(Revenue_Attainment_Pct) OVER (
            ORDER BY Month_Start
        ) AS Previous_Revenue_Attainment,

        LAG(Profit_Attainment_Pct) OVER (
            ORDER BY Month_Start
        ) AS Previous_Profit_Attainment,

        AVG(Revenue_Attainment_Pct) OVER (
            ORDER BY Month_Start
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ) AS Revenue_Attainment_3M_Avg,

        AVG(Profit_Attainment_Pct) OVER (
            ORDER BY Month_Start
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ) AS Profit_Attainment_3M_Avg

    FROM Monthly_Performance
)

SELECT
    Month_Start,

    Actual_Revenue,
    Revenue_Target,

    CAST(Revenue_Attainment_Pct AS DECIMAL(10,2))
        AS Revenue_Attainment_Pct,

    CAST(
        Revenue_Attainment_Pct - Previous_Revenue_Attainment
        AS DECIMAL(10,2)
    ) AS Revenue_Attainment_MoM_Change_PP,

    CAST(Revenue_Attainment_3M_Avg AS DECIMAL(10,2))
        AS Revenue_Attainment_3M_Avg,

    Actual_Profit,
    Profit_Target,

    CAST(Profit_Attainment_Pct AS DECIMAL(10,2))
        AS Profit_Attainment_Pct,

    CAST(
        Profit_Attainment_Pct - Previous_Profit_Attainment
        AS DECIMAL(10,2)
    ) AS Profit_Attainment_MoM_Change_PP,

    CAST(Profit_Attainment_3M_Avg AS DECIMAL(10,2))
        AS Profit_Attainment_3M_Avg,

    CASE
        WHEN Revenue_Attainment_Pct >= 100
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Revenue_Target_Status,

    CASE
        WHEN Profit_Attainment_Pct >= 100
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Profit_Target_Status

FROM Monthly_Trends

ORDER BY Month_Start;
GO









USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 18E: ANNUAL TARGET PERFORMANCE
-- 2026 INCLUDES JANUARY-SEPTEMBER ONLY
-- =====================================================

WITH Annual_Actuals AS (
    SELECT
        YEAR(Order_Date) AS Sales_Year,

        COUNT(*) AS Completed_Orders,

        SUM(Net_Revenue) AS Actual_Revenue,

        SUM(Operating_Profit) AS Actual_Profit

    FROM raw.fact_sales

    WHERE Order_Status = 'Completed'

    GROUP BY YEAR(Order_Date)
),

Annual_Targets AS (
    SELECT
        YEAR(Month_Start) AS Sales_Year,

        COUNT(DISTINCT Month_Start) AS Target_Months,

        SUM(Revenue_Target) AS Revenue_Target,

        SUM(Profit_Target) AS Profit_Target

    FROM raw.fact_targets

    GROUP BY YEAR(Month_Start)
),

Annual_Performance AS (
    SELECT
        t.Sales_Year,
        t.Target_Months,

        COALESCE(a.Completed_Orders, 0)
            AS Completed_Orders,

        COALESCE(a.Actual_Revenue, 0)
            AS Actual_Revenue,

        t.Revenue_Target,

        COALESCE(a.Actual_Profit, 0)
            AS Actual_Profit,

        t.Profit_Target,

        COALESCE(a.Actual_Revenue, 0)
            - t.Revenue_Target
            AS Revenue_Variance,

        COALESCE(a.Actual_Profit, 0)
            - t.Profit_Target
            AS Profit_Variance,

        100.0 * COALESCE(a.Actual_Revenue, 0)
        / NULLIF(t.Revenue_Target, 0)
            AS Revenue_Attainment_Pct,

        100.0 * COALESCE(a.Actual_Profit, 0)
        / NULLIF(t.Profit_Target, 0)
            AS Profit_Attainment_Pct

    FROM Annual_Targets t

    LEFT JOIN Annual_Actuals a
        ON t.Sales_Year = a.Sales_Year
),

Annual_Trends AS (
    SELECT
        *,

        LAG(Revenue_Attainment_Pct) OVER (
            ORDER BY Sales_Year
        ) AS Previous_Revenue_Attainment,

        LAG(Profit_Attainment_Pct) OVER (
            ORDER BY Sales_Year
        ) AS Previous_Profit_Attainment

    FROM Annual_Performance
)

SELECT
    Sales_Year,
    Target_Months,
    Completed_Orders,

    Actual_Revenue,
    Revenue_Target,
    Revenue_Variance,

    CAST(Revenue_Attainment_Pct AS DECIMAL(10,2))
        AS Revenue_Attainment_Pct,

    CAST(
        Revenue_Attainment_Pct
        - Previous_Revenue_Attainment
        AS DECIMAL(10,2)
    ) AS Revenue_Attainment_YoY_Change_PP,

    Actual_Profit,
    Profit_Target,
    Profit_Variance,

    CAST(Profit_Attainment_Pct AS DECIMAL(10,2))
        AS Profit_Attainment_Pct,

    CAST(
        Profit_Attainment_Pct
        - Previous_Profit_Attainment
        AS DECIMAL(10,2)
    ) AS Profit_Attainment_YoY_Change_PP,

    CASE
        WHEN Revenue_Variance >= 0
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Revenue_Target_Status,

    CASE
        WHEN Profit_Variance >= 0
        THEN 'Target Met'
        ELSE 'Below Target'
    END AS Profit_Target_Status

FROM Annual_Trends

ORDER BY Sales_Year;
GO





USE Business_Performance_Analytics;
GO

-- =====================================================
-- STEP 19: FINAL SQL KPI VALIDATION
-- =====================================================

WITH Sales_KPIs AS (
    SELECT
        COUNT(*) AS Total_Orders,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN 1 ELSE 0 END) AS Completed_Orders,

        SUM(CASE WHEN Order_Status = 'Cancelled'
            THEN 1 ELSE 0 END) AS Cancelled_Orders,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Net_Revenue ELSE 0 END)
            AS Completed_Revenue,

        SUM(CASE WHEN Order_Status = 'Completed'
            THEN Operating_Profit ELSE 0 END)
            AS Completed_Operating_Profit,

        SUM(CASE WHEN Order_Status = 'Completed'
                  AND Operating_Profit < 0
            THEN 1 ELSE 0 END)
            AS Loss_Making_Orders

    FROM raw.fact_sales
),

Return_KPIs AS (
    SELECT
        COUNT(*) AS Completed_Returns,
        COALESCE(SUM(r.Refund_Amount), 0)
            AS Completed_Refunds

    FROM raw.fact_returns r

    INNER JOIN raw.fact_sales s
        ON r.Order_ID = s.Order_ID

    WHERE s.Order_Status = 'Completed'
      AND r.Return_Date <= '2026-10-14'
),

Target_KPIs AS (
    SELECT
        COUNT(*) AS Target_Records,
        COUNT(DISTINCT Month_Start) AS Target_Months,
        COUNT(DISTINCT Region_ID) AS Target_Regions,
        SUM(Revenue_Target) AS Revenue_Target,
        SUM(Profit_Target) AS Profit_Target

    FROM raw.fact_targets
),

Dimension_KPIs AS (
    SELECT
        (SELECT COUNT(*) FROM raw.dim_customers)
            AS Total_Customers,

        (SELECT COUNT(*) FROM raw.dim_products)
            AS Total_Products,

        (SELECT COUNT(*) FROM raw.dim_regions)
            AS Total_Regions,

        (SELECT COUNT(*) FROM raw.dim_salespersons)
            AS Total_Salespersons
)

SELECT
    s.Total_Orders,
    s.Completed_Orders,
    s.Cancelled_Orders,

    d.Total_Customers,
    d.Total_Products,
    d.Total_Regions,
    d.Total_Salespersons,

    s.Completed_Revenue,
    s.Completed_Operating_Profit,
    s.Loss_Making_Orders,

    r.Completed_Returns,
    r.Completed_Refunds,

    s.Completed_Revenue - r.Completed_Refunds
        AS Revenue_After_Refunds,

    t.Target_Records,
    t.Target_Months,
    t.Target_Regions,

    t.Revenue_Target,
    t.Profit_Target,

    CAST(
        100.0 * s.Completed_Revenue
        / NULLIF(t.Revenue_Target, 0)
        AS DECIMAL(10,2)
    ) AS Revenue_Attainment_Pct,

    CAST(
        100.0 * s.Completed_Operating_Profit
        / NULLIF(t.Profit_Target, 0)
        AS DECIMAL(10,2)
    ) AS Profit_Attainment_Pct,

    CASE
        WHEN s.Total_Orders = 75000
         AND s.Completed_Orders = 65554
         AND s.Cancelled_Orders = 9446
         AND d.Total_Customers = 4000
         AND d.Total_Products = 400
         AND d.Total_Regions = 12
         AND d.Total_Salespersons = 96
         AND s.Loss_Making_Orders = 989
         AND r.Completed_Returns = 2744
         AND t.Target_Records = 540
         AND t.Target_Months = 45
         AND t.Target_Regions = 12
         AND ABS(s.Completed_Revenue
                 - 2048039191.72) < 0.05
         AND ABS(s.Completed_Operating_Profit
                 - 496573515.04) < 0.05
         AND ABS(r.Completed_Refunds
                 - 79409325.81) < 0.05
        THEN 'PASS'
        ELSE 'REVIEW'
    END AS Final_Validation_Status

FROM Sales_KPIs s
CROSS JOIN Return_KPIs r
CROSS JOIN Target_KPIs t
CROSS JOIN Dimension_KPIs d;
GO


