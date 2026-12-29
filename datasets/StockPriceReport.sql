/*
====================================================================================================
📈 Data Warehouse: Reporting Object - Integrated Stock & Financial Performance View
   
Description: An advanced analytical view that merges fundamental financial data (Revenue/Net Income)
             with technical stock market data (Price/Volatility). 
             
             It serves as a tool for "Fundamental Analysis", allowing users to spot divergences 
             between a company's financial health and its market valuation.
====================================================================================================
The view implements complex logic to derive the following insights:

1.  Risk Assessment (Drawdown):
    -   Max Drawdown: Calculates the percentage loss from the quarterly High to the quarterly Low.
        This is a key metric for assessing the risk/volatility of holding the asset.

2.  Valuation Trends:
    -   Price-to-Sales Proxy: Tracks the trend of (Stock Price / Revenue). While not a strict P/S ratio 
        (due to outstanding shares variance), its trend indicates if the market is paying more or less 
        for each unit of revenue over time.

3.  Market Sentiment & Divergence (The "Alpha" Signal):
    -   Undervalued Signal: Flags periods where Revenue GREW YoY, but Stock Price FELL YoY.
    -   Overvalued Signal: Flags periods where Revenue FELL YoY, but Stock Price ROSE YoY.
    -   This logic helps analysts identify market inefficiencies.

4.  Growth Metrics:
    -   Standard QoQ and YoY percentage changes for both Stock Price and Revenue.

====================================================================================================
*/

CREATE VIEW gold.stock_price_report AS
WITH sp_report AS
    (
    SELECT 
    fs.company_id,
    dc.company_name,
    dc.ticker,
    fs.fiscal_period,
    fr.revenue_pln_mln,
    fr.net_income_pln_mln,
    fs.stock_price_open,
    fs.stock_price_max,
    fs.stock_price_min,
    CAST(fs.stock_price_min - fs.stock_price_max AS DECIMAL(10,2)) AS price_drop,
    fs.stock_price_close,
    ((stock_price_close - LAG(fs.stock_price_close) OVER (PARTITION BY dc.company_id ORDER BY fs.fiscal_period))
    /NULLIF(ABS(LAG(fs.stock_price_close) OVER (PARTITION BY dc.company_id ORDER BY fs.fiscal_period)), 0)) * 100 AS qoq_price_change,
    LAG(fr.revenue_pln_mln, 4) OVER (PARTITION BY fr.company_id ORDER BY fs.fiscal_period) AS prev_year_rev,
    ((fs.stock_price_close - LAG(fs.stock_price_close, 4) OVER (PARTITION BY dc.company_id ORDER BY fs.fiscal_period)) 
    /NULLIF(ABS(LAG(fs.stock_price_close, 4) OVER (PARTITION BY dc.company_id ORDER BY fs.fiscal_period)), 0)) * 100 AS yoy_price_change,
    LAG(fs.stock_price_close, 4) OVER (PARTITION BY dc.company_id ORDER BY fs.fiscal_period) AS prev_year_price,
    dc.industry
    FROM gold.fact_stockprice AS fs
    LEFT JOIN gold.dim_company AS dc
    ON fs.company_id = dc.company_id
    LEFT JOIN gold.fact_results AS fr
    ON fr.company_id = fs.company_id AND fr.fiscal_period = fs.fiscal_period
    )
SELECT 
company_id,
company_name,
ticker,
fiscal_period,
revenue_pln_mln,
net_income_pln_mln,
stock_price_open,
stock_price_max,
stock_price_min,
CONCAT(CAST(price_drop/NULLIF(ABS(stock_price_max), 0) * 100 AS DECIMAL(10,2)), '%') AS max_drawdown,
stock_price_close,
CAST(stock_price_close/NULLIF(revenue_pln_mln, 0) AS DECIMAL(10,2)) AS pr_to_sales_trend,
CASE WHEN qoq_price_change IS NULL THEN 'n/a'
     ELSE CONCAT(CAST(CAST(qoq_price_change AS DECIMAL(10,2)) AS NVARCHAR(50)), '%')
END AS qoq_price_change_pct,
CASE WHEN yoy_price_change IS NULL THEN 'n/a'
     ELSE CONCAT(CAST(CAST(yoy_price_change AS DECIMAL(10,2)) AS NVARCHAR(50)), '%')
END AS yoy_price_change_pct,
CASE WHEN prev_year_rev IS NULL THEN 'n/a'
     ELSE CONCAT(CAST(((revenue_pln_mln - prev_year_rev) / NULLIF(ABS(prev_year_rev), 0)) * 100 AS DECIMAL(10,2)), '%') 
END AS yoy_rev_change_pct,
CASE WHEN (revenue_pln_mln > prev_year_rev) AND (stock_price_close < prev_year_price) THEN 'Undervalued Signal' 
     WHEN (revenue_pln_mln < prev_year_rev) AND (stock_price_close > prev_year_price) THEN 'Overvalued Signal'  
     ELSE 'Level'
END AS market_sentiment_check
FROM sp_report;