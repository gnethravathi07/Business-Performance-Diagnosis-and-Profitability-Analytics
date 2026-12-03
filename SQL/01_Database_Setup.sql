
IF DB_ID('Business_Performance_Analytics') IS NULL
BEGIN
    CREATE DATABASE Business_Performance_Analytics;
END;
GO

USE Business_Performance_Analytics;
GO

SELECT
    DB_NAME() AS Current_Database,
    'Database setup successful' AS Status;

 

SELECT
    DB_NAME() AS Database_Name,
    'PASS' AS Validation_Status;


    
USE Business_Performance_Analytics;
GO

-- Create schema for dimension tables
IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'dim'
)
BEGIN
    EXEC('CREATE SCHEMA dim');
END;
GO

-- Create schema for fact tables
IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'fact'
)
BEGIN
    EXEC('CREATE SCHEMA fact');
END;
GO

-- Verify schemas
SELECT
    name AS Schema_Name,
    'PASS' AS Validation_Status
FROM sys.schemas
WHERE name IN ('dim', 'fact')
ORDER BY name;



