IF OBJECT_ID ('bronze.companies_info', 'U') IS NOT NULL
    DROP TABLE bronze.companies_info;
CREATE TABLE bronze.companies_info (
    company_id INT IDENTITY(1,1) PRIMARY KEY,
    ticker VARCHAR(10) NOT NULL,
    company_name VARCHAR(100),
    sector VARCHAR(50),
    industry VARCHAR(50)
);

IF OBJECT_ID ('bronze.fin_reports', 'U') IS NOT NULL
    DROP TABLE bronze.fin_reports;
CREATE TABLE bronze.fin_reports (
    company_id INT,
    fiscal_period VARCHAR(10), 
    revenue_pln_mln DECIMAL(10,2),
    net_income_pln_mln DECIMAL(10,2),
    ebitda_pln_mln DECIMAL(10,2),
    ebit_pln_mln DECIMAL(10,2)
);

IF OBJECT_ID ('bronze.key_metrics', 'U') IS NOT NULL
    DROP TABLE bronze.key_metrics;

CREATE TABLE bronze.key_metrics (
    company_id INT,
    fiscal_period DATE,
    stock_price_open DECIMAL(10,2),
    stock_price_max DECIMAL(10,2),   
    stock_price_min DECIMAL(10,2), 
    stock_price_close DECIMAL(10,2)
      
);
