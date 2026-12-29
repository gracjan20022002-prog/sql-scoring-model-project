/*
=====================================================================================================================================
🥈 Data Warehouse: Silver Layer - Data Quality & Validation Script
This script performs comprehensive quality checks on the Silver layer.
It acts as a diagnostic tool to validate data integrity, consistency, and completeness after the ETL process.
=====================================================================================================================================
The validation logic covers the following key Data Quality dimensions:

1.  Uniqueness & String Hygiene (silver.companies_info):
    -   Duplicate Detection: Checks for violation of Primary Key constraints on 'company_id'.
    -   Whitespace Auditing: Identifies unnecessary leading/trailing spaces in text fields (Sector, Industry) that could affect grouping.

2.  Business Rules & Domain Integrity (silver.fin_reports):
    -   Range Constraints: Validates that 'company_id' falls within the expected range (1-10) and filters out invalid identifiers.
    -   Financial Logic: Flags anomalies such as negative Revenue or NULL values where strict numeric data is required.

3.  Referential Integrity & Temporal Consistency (silver.key_metrics):
    -   Orphan Records: Identifies metric records that do not have a corresponding parent record in the financial reports table.
    -   Date Validity: Uses TRY_CAST to detect deformed date strings before enforcing strict DATE data types.
    -   Price Anomalies: Checks for impossible values (e.g., negative stock prices) and out-of-bounds dates (future dates or legacy data < 2022).

=====================================================================================================================================
*/
-- silver.companies_info
-- Checking for Nulls or Duplicates in Primary Key
SELECT 
company_id,
COUNT(*) AS nr_of_same_companies
FROM silver.companies_info
GROUP BY company_id
HAVING COUNT(*) > 1;


-- Checking for useless spaces
SELECT 
company_name
FROM silver.companies_info
WHERE company_name != TRIM(company_name);

SELECT 
sector
FROM silver.companies_info
WHERE sector != TRIM(sector);

SELECT 
industry
FROM silver.companies_info
WHERE industry != TRIM(industry);

-- silver.fin_reports
-- Checking for Nulls or Duplicates in Primary Key
SELECT 
company_id,
fiscal_period,
COUNT(*) AS nr_of_same_companies
FROM silver.fin_reports
GROUP BY company_id, fiscal_period
HAVING COUNT(*) > 1;

-- Checking for unwanted companies
SELECT
DISTINCT company_id
FROM silver.fin_reports
GROUP BY company_id
HAVING company_id IS NULL OR company_id NOT BETWEEN 1 AND 10;


-- Checking for Nulls and Negative Numbers
SELECT 
revenue_pln_mln
FROM silver.fin_reports
WHERE revenue_pln_mln < 0 OR revenue_pln_mln IS NULL;

-- silver.key_metrics
-- Checking possible invalid Dates
SELECT 
fiscal_period
FROM silver.key_metrics
WHERE TRY_CAST(fiscal_period AS DATE) IS NULL
	AND fiscal_period IS NOT NULL;


-- Checking the quality of the Data
SELECT
company_id,
fiscal_period,
stock_price_open,
stock_price_min,
stock_price_max,
stock_price_close
FROM silver.key_metrics
WHERE fiscal_period NOT IN (SELECT fiscal_period FROM silver.fin_reports);

SELECT 
stock_price_max
FROM silver.key_metrics
WHERE stock_price_max < 0; 

SELECT DISTINCT 
fiscal_period 
FROM silver.key_metrics
WHERE fiscal_period < '2022-03-31' OR fiscal_period > GETDATE();

