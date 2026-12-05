-- Purpose is to clean and standardize sale listings into snake_case, handle nulls, and calculate price per square meter.

CREATE OR REPLACE TABLE `apartment-price-515315.silver.sale_listings` AS
SELECT
  id,
  snapshot_month,
  INITCAP(TRIM(city)) AS city,
  CASE
    WHEN LOWER(TRIM(type)) = 'apartmentbuilding' THEN 'apartment'
    WHEN LOWER(TRIM(type)) = 'blockofflats' THEN 'block_of_flats'
    WHEN LOWER(TRIM(type)) = 'tenement' THEN 'tenement'
    ELSE 'other'
  END AS property_type,
  squareMeters AS square_meters,
  CAST(rooms AS INT64) AS rooms,
  CAST(buildYear AS INT64) AS build_year,
  latitude,
  longitude,
  centreDistance AS distance_to_centre,
  CASE
    WHEN LOWER(TRIM(ownership)) = 'condominium' THEN 'condominium'
    WHEN LOWER(TRIM(ownership)) = 'cooperative' THEN 'cooperative'
    WHEN LOWER(TRIM(ownership)) = 'udział' THEN 'share'
    ELSE 'other'
  END AS ownership_type,
  COALESCE(condition, 'unknown') AS condition_cleaned,
  hasParkingSpace AS has_parking,
  hasBalcony AS has_balcony,
  COALESCE(hasElevator, FALSE) AS has_elevator,
  hasSecurity AS has_security,
  hasStorageRoom AS has_storage,
  price AS price_pln,
  ROUND(SAFE_DIVIDE(price, squareMeters), 2) AS price_per_m2
FROM `apartment-price-515315.bronze.sale_listings`;
