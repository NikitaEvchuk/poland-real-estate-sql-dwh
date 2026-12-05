# Poland Real Estate Market SQL Data Warehouse and Analytics

[![SQL](https://img.shields.io/badge/SQL-Google_BigQuery-4285F4?style=for-the-badge&logo=googlebigquery&logoColor=white)](https://cloud.google.com/bigquery)
[![Architecture](https://img.shields.io/badge/Architecture-Medallion_DWH-F5B301?style=for-the-badge)](#architecture-medallion-and-star-schema)
[![Power BI](https://img.shields.io/badge/-Power_BI-F2C811?style=for-the-badge&logo=plotly&logoColor=white)](#power-bi-dashboard)

This is an end-to-end SQL Data Warehouse and analytics project built on **266,415 monthly apartment listing snapshots** (195,568 for sale and 70,847 for rent) across the **15 largest cities in Poland** from August 2023 to June 2024.

Instead of running ad-hoc queries on flat CSV files, I organized the whole pipeline in **Google BigQuery** using the **Medallion Architecture (Bronze, Silver, Gold)** and a **Star Schema**. All cleaning, aggregations, and business KPIs shown on the dashboard are calculated inside SQL views in BigQuery, so **Power BI** connects directly to the Gold layer for visualization.

---

## Business Questions

Anyone looking to buy or invest in Polish real estate usually wants clear answers to four practical questions.

1. Where in Poland does an apartment pay itself off the fastest through rent, and which cities are too expensive for rental investing?
2. Which cities hold most of the housing supply, and how does the balance between sales and rentals look across Poland?
3. Do small studios actually bring a higher rental return than larger apartments, or does their high price per square meter reduce the yield?
4. How much cheaper do apartments get as you move further away from the city center in major cities like Warszawa and Kraków?

---

## Power BI Dashboard

Power BI connects directly to the four `gold.report_*` views in BigQuery using Import mode.

### Page 1. Market Overview
![Market Overview Dashboard](docs/market_overview.png)

### Page 2. Geolocation Price Analysis
![Geolocation Price Analysis Dashboard](docs/geo_price_analysis.png)

You can download and interact with the full file in [`dashboard/poland_market_analytics.pbix`](dashboard/poland_market_analytics.pbix) or inspect the exported Gold report tables directly on GitHub in [`outputs/`](outputs/).

---

## Architecture Medallion and Star Schema

```mermaid
flowchart LR
    subgraph SRC["Raw Sources (Kaggle)"]
        A1["11 Monthly Sale CSVs (Aug 2023 - Jun 2024)"]
        A2["8 Monthly Rent CSVs (Nov 2023 - Jun 2024)"]
    end

    subgraph BR["Bronze Layer (Raw)"]
        B1["bronze.sale_listings (195,568 rows)"]
        B2["bronze.rent_listings (70,847 rows)"]
    end

    subgraph SL["Silver Layer (Cleaned)"]
        S1["silver.sale_listings"]
        S2["silver.rent_listings"]
    end

    subgraph GD["Gold Layer (Star Schema + Reporting Views)"]
        D1["dim_cities (15 PL cities)"]
        D2["dim_dates (11 months)"]
        F1["fact_sales"]
        F2["fact_rent"]
        V1["report_cities"]
        V2["report_monthly_market"]
        V3["report_size_segments"]
        V4["report_geo_grid"]
    end

    subgraph BI["Consumption Layer"]
        P1["Power BI (2 Pages)"]
        P2["CSV Report Exports"]
    end

    A1 --> B1 --> S1 --> F1
    A2 --> B2 --> S2 --> F2
    D1 --> F1
    D1 --> F2
    D2 --> F1
    D2 --> F2
    F1 --> V1
    F2 --> V1
    F1 --> V2
    F2 --> V2
    F1 --> V3
    F2 --> V3
    F1 --> V4
    F2 --> V4
    V1 --> P1
    V2 --> P1
    V3 --> P1
    V4 --> P1
    V1 --> P2
```

### 1. Bronze Layer (`scripts/01_bronze/`)
The original dataset from [Kaggle (Apartment Prices in Poland)](https://www.kaggle.com/datasets/krzysztofjamroz/apartment-prices-in-poland) came as 19 separate monthly CSV files where the month existed only in the file name. I merged the raw files into `bronze.sale_listings` and `bronze.rent_listings` without modifying any values and added one metadata column called `snapshot_month` (`YYYY-MM-01`).

Before cleaning anything, I ran a Data Quality audit on both Bronze tables in BigQuery.
- Verified composite-key uniqueness on `(id, snapshot_month)` using `GROUP BY ... HAVING COUNT(*) > 1` and confirmed **0 duplicates**.
- Measured missing values with `COUNTIF(... IS NULL)` across key columns.
- Checked numeric boundaries (`MIN`, `MAX`, negative prices, `floor > floorCount`, invalid `buildYear`).
- Inspected categorical columns and found Polish text (`udział` in `ownership`), mixed `camelCase` (`blockOfFlats`), and missing values in `hasElevator` and `condition`.

### 2. Silver Layer (`scripts/02_silver/`)
I built two cleaned physical tables (`silver.sale_listings` and `silver.rent_listings`) with `CREATE OR REPLACE TABLE`.
- Selected only relevant analytical columns and standardized all names to `snake_case`.
- Cast `rooms` and `buildYear` to `INT64` and cleaned categories using `INITCAP(TRIM(...))` for cities, exact `CASE WHEN LOWER(TRIM(...))` mapping for `property_type` (`block_of_flats`, `apartment`, `tenement`, `other`), and translated `'udział'` into `'share'` in `ownership_type`.
- Handled missing values deliberately with `COALESCE(condition, 'unknown')` and `COALESCE(hasElevator, FALSE)`, while keeping numeric `NULL`s in `build_year` so averages stay accurate.
- Created the core metric `price_per_m2` with `ROUND(SAFE_DIVIDE(price, squareMeters), 2)` and verified full row-count parity with Bronze (`195,568` sale rows and `70,847` rent rows).

### 3. Gold Layer and Star Schema (`scripts/03_gold_model/`)
To keep descriptive context separate from numerical facts, I built a Star Schema in `gold`.
- **`gold.dim_cities`** was created using BigQuery `UNNEST([STRUCT(...)])` with a surrogate `city_key` (`ROW_NUMBER()`), Polish city names (`Kraków`, `Łódź`, `Wrocław`, `Gdańsk`, `Poznań`), `voivodeship`, `market_tier`, and city coordinates.
- **`gold.dim_dates`** splits `snapshot_month` into `year`, `month`, and `quarter`.
- **`gold.fact_sales`** and **`gold.fact_rent`** serve as clean fact views linked to both dimensions.

---

## Exploratory SQL Analytics (`scripts/04_analytics/`)

Before designing the final BI views, I ran standalone analytical queries on top of the Star Schema (for both sale and rent markets) to explore trends, test hypotheses, and decide which metrics belonged in the final reports.

| # | Analytical Pattern | What It Measures | Key SQL Techniques |
|---|---|---|---|
| 1 | **Cumulative Analysis** | Monthly inflow of brand-new unique listings entering the market | Multi-step CTEs, `MIN(snapshot_month)` per `listing_id`, `SUM() OVER (ORDER BY ...)` |
| 2 | **3-Month Moving Average** | Smoothed price-per-m² trend without old months distorting recent values | Window frame `AVG() OVER (ORDER BY snapshot_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)` |
| 3 | **MoM Performance Analysis** | Each city's monthly price vs its overall city average and previous month | `AVG() OVER (PARTITION BY city_pl)`, `LAG() OVER (PARTITION BY city_pl ORDER BY snapshot_month)`, `SAFE_DIVIDE`, `CASE WHEN` |
| 4 | **Part-to-Whole Analysis** | Percentage share of total Polish listings held by each city and property type | `COUNT(DISTINCT listing_id)` and `SUM(...) OVER ()` |
| 5 | **Size and Liquidity Segmentation** | Supply by apartment size and whether long-stay (`4+ months`) listings are overpriced vs their city average | `CASE WHEN` bucketing (`Studio`, `Compact`, `Family`, `Large`), city benchmarking |

---

## Gold Reporting Views (`scripts/05_gold_reports/`)

After validating the patterns above, I consolidated the most useful metrics into four reusable SQL views in `gold` for end users and Power BI.

1. **`gold.report_cities`** joins pre-aggregated `sales_agg` and `rent_agg` CTEs into 15 city rows without fan-out, providing median prices, market share `%`, **Gross Rental Yield (%)**, **Payback Years**, **Sale-to-Rent Ratio**, and estimated market value.
2. **`gold.report_monthly_market`** tracks monthly median and average prices plus Month-over-Month (`MoM %`) changes for both sale and rent markets at `(snapshot_month, city_pl)` grain using `FULL OUTER JOIN`.
3. **`gold.report_size_segments`** compares sale volume, rent volume, median prices, and rental yield across `Studio`, `Compact`, `Family`, and `Large` apartments.
4. **`gold.report_geo_grid`** keeps the latest snapshot per listing via `ROW_NUMBER()`, groups listings into `~1x1 km` spatial cells (`ROUND(latitude, 2)` and `ROUND(longitude, 2)`), and joins sale and rent metrics with local `grid_yield_pct` for map visualization.

---

## Key Analytical Findings

1. **Strong Concentration in Top 3 Hubs**
   Warszawa alone holds **34.4%** of unique sale listings and **39.0%** of rental listings. Together with Kraków (**15.3%**) and Wrocław (**10.3%**), the top three cities represent **60.0%** of all residential sale supply in the dataset.

2. **Regional Cities Outperform Major Hubs on Rental Yield**
   The highest median gross rental yields appear in **Radom (7.59%, 13.2 years payback)**, **Katowice (7.35%)**, **Częstochowa (7.30%)**, **Szczecin (7.19%)**, and **Bydgoszcz (7.16%)**. Expensive capital-appreciation markets show much lower yields, led by **Kraków (5.09%, 19.7 years payback)**, **Gdynia (5.61%)**, and **Warszawa (5.70%, 17.6 years payback, median sale price 16,900 PLN/m²)**.

3. **Small Studios Do Not Deliver the Highest Yield**
   Compact apartments (`35-55 m²`) dominate supply with **45.6%** of sales and **51.2%** of rentals. Studios (`< 35 m²`) carry the highest purchase price per square meter (**15,894 PLN/m²**), which pushes their median gross yield down to **5.72%**. Large apartments (`80+ m²`) have a lower median purchase price per square meter (**12,245 PLN/m²**) combined with strong rents (**72.7 PLN/m²**), reaching **7.13% gross yield**.

4. **Clear Distance Gradient Inside Major Cities**
   Spatial grid analysis confirms a steep price drop moving away from city centers. In Warszawa, central districts cluster around **20k-24k PLN/m²**, while areas 12-16 km from the center drop to **11k-14k PLN/m²**.

---

## Tech Stack and Data Source

- **SQL and Data Warehouse** Google BigQuery (CTEs, Window Functions, `APPROX_QUANTILES`, `SAFE_DIVIDE`, `UNNEST`/`STRUCT`, `FULL OUTER JOIN`, Medallion Architecture, Star Schema)
- **Visualization** Power BI Desktop connected directly to BigQuery Gold views
- **Source Dataset** [Apartment Prices in Poland on Kaggle](https://www.kaggle.com/datasets/krzysztofjamroz/apartment-prices-in-poland) (raw CSV files are excluded due to size and can be merged using `scripts/00_prep/merge_monthly_csvs.py`)
