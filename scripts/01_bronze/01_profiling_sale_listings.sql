-- Purpose is to check raw sale listings for duplicates, missing values, anomalies, and category distributions before cleaning.

SELECT
  id,
  snapshot_month,
  COUNT(*) AS cnt
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY id, snapshot_month
HAVING COUNT(*) > 1;

SELECT
  COUNT(*) AS total_rows,
  COUNTIF(price IS NULL) AS price_nulls,
  COUNTIF(squareMeters IS NULL) AS square_meters_nulls,
  COUNTIF(city IS NULL) AS city_nulls,
  COUNTIF(snapshot_month IS NULL) AS snapshot_month_nulls,
  COUNTIF(condition IS NULL) AS condition_nulls,
  COUNTIF(buildYear IS NULL) AS build_year_nulls
FROM `apartment-price-515315.bronze.sale_listings`;

SELECT
  MIN(price) AS min_price,
  MAX(price) AS max_price,
  MIN(squareMeters) AS min_sqm,
  MAX(squareMeters) AS max_sqm,
  COUNTIF(price <= 0) AS invalid_price_cnt,
  COUNTIF(squareMeters <= 0) AS invalid_sqm_cnt,
  COUNTIF(floor > floorCount) AS floor_gt_floor_count_cnt,
  COUNTIF(buildYear < 1800 OR buildYear > 2025) AS invalid_build_year_cnt,
  COUNTIF(rooms <= 0) AS invalid_rooms_cnt
FROM `apartment-price-515315.bronze.sale_listings`;

SELECT
  type,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY type
ORDER BY rows_count DESC;

SELECT
  city,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY city
ORDER BY rows_count DESC;

SELECT
  ownership,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY ownership
ORDER BY rows_count DESC;

SELECT
  COALESCE(condition, 'unknown') AS condition_cleaned,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY condition
ORDER BY rows_count DESC;

SELECT
  hasBalcony,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY hasBalcony
ORDER BY rows_count DESC;

SELECT
  hasElevator,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY hasElevator
ORDER BY rows_count DESC;

SELECT
  hasParkingSpace,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY hasParkingSpace
ORDER BY rows_count DESC;

SELECT
  hasSecurity,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY hasSecurity
ORDER BY rows_count DESC;

SELECT
  hasStorageRoom,
  COUNT(*) AS rows_count
FROM `apartment-price-515315.bronze.sale_listings`
GROUP BY hasStorageRoom
ORDER BY rows_count DESC;
