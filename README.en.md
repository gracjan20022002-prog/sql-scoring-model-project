<div align="center">

[Polski](README.md) · **English**

# Data warehouse for companies listed on the Warsaw Stock Exchange

**Financial results and share prices of ten companies listed in Warsaw, in one data warehouse<br>
on SQL Server, with two Power BI reports.**

![SQL Server](https://img.shields.io/badge/SQL_Server-T--SQL-CC2927)
![Power BI](https://img.shields.io/badge/Power_BI-2_reports-F2C811)

[Data flow](#data-flow) · [Data model](#data-model) · [Reports](#power-bi-reports) · [Running the project](#running-the-project)

</div>

![Financial results report: revenue, net income, EBITDA and margins quarter by quarter](https://github.com/user-attachments/assets/cd342c17-7f0c-4c2e-b639-4c47f1e013a1)

## About the project

The project puts the quarterly financial results of companies next to their share prices from the same quarters.
This shows whether the price follows the results or moves away from them. The data goes through the bronze, silver
and gold layers, and the Power BI reports read it at the end.

Companies: Asseco Poland, Benefit Systems, Cyber_Folks, Digital Network, Kruk, LPP, Synektik, Text, Vercom and XTB.

| Area | Scope |
|---|---|
| Financial results | revenue, net income, EBITDA and EBIT; 15 quarters, from Q1 2022 to Q3 2025 |
| Share prices | open, high, low and close from the same 15 quarters |
| Warehouse | 6 tables, 5 views and 2 loading procedures |
| Reports | 2 in Power BI, with a choice of company and period |

### Data sources

| File | Source |
|---|---|
| `docs/sm_financials.csv` | quarterly company results from [BiznesRadar](https://www.biznesradar.pl) |
| `docs/sm_metrics.csv` | quarterly prices from [Stooq](https://stooq.pl), downloaded in December 2025 |

The data is used only for learning and for presenting the project. The MIT license covers the code, not the data in
the CSV files.

## Data flow

1. **Bronze.** The `bronze.load_bronze` procedure clears the tables and loads the CSV files into them with
   `BULK INSERT`. The data stays exactly as it came.
2. **Silver.** The `silver.load_silver` procedure removes extra spaces and duplicate companies, unifies industry names
   (`Tech` → `Technology`) and turns the quarter label into the date on which the quarter ends (`I Q 2022` →
   `2022-03-31`). It also removes prices from quarters that have no financial results yet. This is how Q4 2025 drops out.
3. **Gold.** Three views arrange the data into a model for the reports: one describes the companies, two hold the
   numbers.
4. **Reports.** Two more views calculate the indicators with window functions. Power BI reads these views and adds
   a few measures of its own.

Both procedures measure how long each table takes to load and print a message when something goes wrong.

## Data model

| View | Type | Contents |
|---|---|---|
| `gold.dim_company` | dimension | company, ticker, sector and industry |
| `gold.fact_results` | facts | financial results, one row per company and quarter |
| `gold.fact_stockprice` | facts | share prices, one row per company and quarter |

Both fact views join to the same dimension, so results and prices can be compared for one company and one quarter.
The columns are described in the [data dictionary](docs/data_dictionary.md).

## Power BI reports

### Financial results

Revenue with a four-quarter average, net income and EBITDA together with their margins, and quarter-over-quarter
changes. The report is at the top of this page and in a [PDF file](docs/Scoring%20Model%20Dashboard.pdf).

### Prices and risk

Price volatility within a quarter, the drop from high to low, the price-to-revenue ratio, and the year-over-year price
change set against the change in revenue. The report is also available as a
[PDF file](docs/SM%20Stock%20Price%20Dashboard.pdf).

![Share price report: volatility, drop, price to revenue and year-over-year change](https://github.com/user-attachments/assets/3ff3176c-a047-40af-bea0-d80335861e27)

### Divergence signal

The price view marks quarters in which the share price and revenue moved in opposite directions compared with the
previous year:

| Revenue year over year | Price year over year | Label |
|---|---|---|
| grew | fell | `Undervalued Signal` |
| fell | grew | `Overvalued Signal` |
| all other cases | | `Level` |

It is a simple rule that points to places worth a closer look. It is not a valuation or investment advice.

## Repository structure

```
├── scripts/
│   ├── schemas_load.sql       database and three schemas
│   ├── bronze/                tables and the procedure that loads the CSV files
│   ├── silver/                tables and the procedure that cleans the data
│   └── gold/                  views: one dimension and two fact views
├── datasets/                  views for the reports and a description of both reports
├── tests/                     data quality checks and analytical queries
└── docs/                      CSV files, Power BI reports, diagrams, data dictionary
```

## Running the project

You need SQL Server and SQL Server Management Studio. The reports open in Power BI Desktop.

1. `scripts/schemas_load.sql` creates the `ScoringModel` database. **If a database with this name already exists, the
   script deletes it.**
2. `scripts/bronze/sm_bronze.SQL` and `scripts/silver/sm_silver.sql` create the tables.
3. `scripts/bronze/sp_bronze.sql` looks for the CSV files in `C:\sql-scoring-model-project\docs`. If the repository is
   somewhere else, change the paths in this file.
4. `sp_bronze.sql` and `sp_silver.sql` create the procedures. Then run them in this order:
   `EXEC bronze.load_bronze;` and `EXEC silver.load_silver;`.
5. `scripts/gold/sm_gold.sql` and the two SQL files in the `datasets/` folder create the views.

## Limitations

- The data ends with Q3 2025 and does not refresh by itself.
- Prices from Stooq are adjusted, so older prices are lower than the ones quoted on the day.
- The results show the state from the turn of 2025 and 2026. Companies sometimes correct figures for earlier quarters.
- The price-to-revenue ratio does not take the number of shares into account. It shows the direction of change within
  one company, but it is not suitable for comparing companies with each other.
- The drop within a quarter is the difference between the high and the low, without checking which came first.
- The paths to the CSV files are fixed in the procedure.

## Working with AI

| Author | AI assistant |
|---|---|
| collecting the data, the data model, procedures and views in T-SQL | descriptions and comments in the files |
| reports and measures in Power BI | review of the finished project, pointing out errors and suggesting fixes |
| applying the fixes and checking them on the database | documentation |
