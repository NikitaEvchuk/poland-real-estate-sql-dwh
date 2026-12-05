-- Purpose is to create the rent fact view linked to dim_cities via city_key.

CREATE OR REPLACE VIEW `apartment-price-515315.gold.fact_rent` AS
SELECT
  r.id AS listing_id,
  c.city_key,
  r.snapshot_month,
  r.property_type,
  r.ownership_type,
  r.build_year,
  r.condition_cleaned,
  r.square_meters,
  r.rooms,
  r.distance_to_centre,
  r.price_pln,
  r.price_per_m2,
  r.has_parking,
  r.has_balcony,
  r.has_elevator,
  r.has_security,
  r.has_storage,
  r.latitude,
  r.longitude
FROM `apartment-price-515315.silver.rent_listings` r
LEFT JOIN `apartment-price-515315.gold.dim_cities` c
  ON r.city = c.city;
