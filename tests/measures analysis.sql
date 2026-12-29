SELECT * FROM gold.fact_results;
SELECT * FROM gold.fact_stockprice;

-- Comparison of quarterly revenues with average revenues

WITH rev_dev AS
(
SELECT 
fr.company_id,
dc.company_name,
fr.fiscal_period,
fr.revenue_pln_mln
FROM gold.fact_results AS fr
LEFT JOIN gold.dim_company AS dc
ON fr.company_id = dc.company_id
GROUP BY 
fr.company_id,
dc.company_name,
fr.fiscal_period,
fr.revenue_pln_mln
)
SELECT
company_id,
company_name,
fiscal_period,
revenue_pln_mln,
CAST(AVG(revenue_pln_mln) OVER (PARTITION BY company_name) AS DECIMAL(10,2)) AS avg_revenue,
CAST(revenue_pln_mln - AVG(revenue_pln_mln) OVER (PARTITION BY company_name) AS DECIMAL(10,2)) AS diff_avg,
CASE WHEN CAST(revenue_pln_mln - AVG(revenue_pln_mln) OVER (PARTITION BY company_name) AS DECIMAL(10,2)) < 0 THEN 'Below Avg'
	 WHEN CAST(revenue_pln_mln - AVG(revenue_pln_mln) OVER (PARTITION BY company_name) AS DECIMAL(10,2)) = 0 THEN 'Avg'
	 ELSE 'Above Avg'
END avg_change
FROM rev_dev
ORDER BY company_id;

-- Year-on-year quarterly revenue comparison

WITH q_rev_comp AS
(
SELECT 
fr.company_id,
dc.company_name,
fr.fiscal_period,
fr.revenue_pln_mln
FROM gold.fact_results AS fr
LEFT JOIN gold.dim_company AS dc
ON fr.company_id = dc.company_id
GROUP BY 
fr.company_id,
dc.company_name,
fr.fiscal_period,
fr.revenue_pln_mln
)
SELECT
company_id,
company_name,
fiscal_period,
revenue_pln_mln,
CASE WHEN LAG(revenue_pln_mln, 4) OVER (PARTITION BY company_name ORDER BY fiscal_period) IS NULL THEN 'n/a'
     ELSE CAST(LAG(revenue_pln_mln, 4) OVER (PARTITION BY company_name ORDER BY fiscal_period) AS NVARCHAR(50))
END prev_year_rev,
CASE WHEN revenue_pln_mln - LAG(revenue_pln_mln, 4) OVER (PARTITION BY company_name ORDER BY fiscal_period) IS NULL THEN 'n/a'
     ELSE CAST(revenue_pln_mln - LAG(revenue_pln_mln, 4) OVER (PARTITION BY company_name ORDER BY fiscal_period) AS NVARCHAR(50))
END q_to_q_comp
FROM q_rev_comp
ORDER BY company_id;

-- Calculating the proportion of quarter revenue to the total revenue

WITH quart_performance AS 
(
SELECT
fr.company_id,
dc.company_name,
fr.fiscal_period,
fr.revenue_pln_mln,
(CAST (fr.revenue_pln_mln AS FLOAT) / SUM(revenue_pln_mln) OVER (PARTITION BY fr.company_id)) * 100 AS rv_per,
SUM(revenue_pln_mln) OVER (PARTITION BY fr.company_id) AS full_revenue
FROM gold.fact_results AS fr
LEFT JOIN gold.dim_company AS dc
ON fr.company_id = dc.company_id
)
SELECT
company_id,
company_name,
fiscal_period,
revenue_pln_mln,
CONCAT(ROUND(rv_per, 2), '%') AS perc_of_total,
full_revenue,
CASE 
	 WHEN rv_per > 6.67 THEN 'Well performing quarter'
	 WHEN rv_per < 6.67 THEN 'Bad performing quarter'
	 ELSE 'Average'
END rev_perf
FROM quart_performance
ORDER BY company_id, rv_per desc;