-- Purpose is to create the calendar dimension table by splitting snapshot_month into year, month, quarter, and year_month.

CREATE OR REPLACE TABLE `apartment-price-515315.gold.dim_dates` AS
SELECT DISTINCT
  snapshot_month,
  EXTRACT(YEAR FROM snapshot_month) AS year,
  EXTRACT(MONTH FROM snapshot_month) AS month,
  EXTRACT(QUARTER FROM snapshot_month) AS quarter,
  FORMAT_DATE('%Y-%m', snapshot_month) AS year_month
FROM `apartment-price-515315.silver.sale_listings`
ORDER BY snapshot_month;
