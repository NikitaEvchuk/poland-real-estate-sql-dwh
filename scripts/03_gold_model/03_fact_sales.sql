-- Purpose is to create the sales fact view linked to dim_cities via city_key.

CREATE OR REPLACE VIEW `apartment-price-515315.gold.fact_sales` AS
SELECT
  s.id AS listing_id,
  c.city_key,
  s.snapshot_month,
  s.property_type,
  s.ownership_type,
  s.build_year,
  s.condition_cleaned,
  s.square_meters,
  s.rooms,
  s.distance_to_centre,
  s.price_pln,
  s.price_per_m2,
  s.has_parking,
  s.has_balcony,
  s.has_elevator,
  s.has_security,
  s.has_storage,
  s.latitude,
  s.longitude
FROM `apartment-price-515315.silver.sale_listings` s
LEFT JOIN `apartment-price-515315.gold.dim_cities` c
  ON s.city = c.city;
