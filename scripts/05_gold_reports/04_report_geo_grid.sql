-- Purpose is to build a spatial geo-grid view using the latest snapshot per listing to visualize inner-city prices and rental yield on a map.

CREATE OR REPLACE VIEW `apartment-price-515315.gold.report_geo_grid` AS
WITH sale_latest_listings AS (
  SELECT
    city_pl,
    lat_grid,
    long_grid,
    COUNT(listing_id) AS sale_listings_cnt,
    ROUND(AVG(price_per_m2), 2) AS avg_sale_price_per_m2,
    ROUND(AVG(price_pln), 2) AS avg_sale_price,
    ROUND(AVG(distance_to_centre), 2) AS avg_distance_to_centre
  FROM (
    SELECT
      s.listing_id,
      c.city_pl,
      ROUND(s.latitude, 2) AS lat_grid,
      ROUND(s.longitude, 2) AS long_grid,
      ROW_NUMBER() OVER (PARTITION BY s.listing_id ORDER BY s.snapshot_month DESC) AS row_num,
      s.price_per_m2,
      s.price_pln,
      s.distance_to_centre
    FROM `apartment-price-515315.gold.fact_sales` s
    JOIN `apartment-price-515315.gold.dim_cities` c
      ON s.city_key = c.city_key
  )
  WHERE row_num = 1
  GROUP BY city_pl, lat_grid, long_grid
),
rent_latest_listings AS (
  SELECT
    city_pl,
    lat_grid,
    long_grid,
    COUNT(listing_id) AS rent_listings_cnt,
    ROUND(AVG(price_per_m2), 2) AS avg_rent_price_per_m2,
    ROUND(AVG(price_pln), 2) AS avg_rent_price,
    ROUND(AVG(distance_to_centre), 2) AS avg_distance_to_centre
  FROM (
    SELECT
      r.listing_id,
      c.city_pl,
      ROUND(r.latitude, 2) AS lat_grid,
      ROUND(r.longitude, 2) AS long_grid,
      ROW_NUMBER() OVER (PARTITION BY r.listing_id ORDER BY r.snapshot_month DESC) AS row_num,
      r.price_per_m2,
      r.price_pln,
      r.distance_to_centre
    FROM `apartment-price-515315.gold.fact_rent` r
    JOIN `apartment-price-515315.gold.dim_cities` c
      ON r.city_key = c.city_key
  )
  WHERE row_num = 1
  GROUP BY city_pl, lat_grid, long_grid
)
SELECT
  city_pl,
  lat_grid,
  long_grid,
  COALESCE(s.avg_distance_to_centre, r.avg_distance_to_centre) AS avg_distance_to_centre,
  s.sale_listings_cnt,
  s.avg_sale_price_per_m2,
  r.rent_listings_cnt,
  r.avg_rent_price,
  ROUND(SAFE_DIVIDE(r.avg_rent_price_per_m2 * 12, s.avg_sale_price_per_m2) * 100, 2) AS grid_yield_pct
FROM sale_latest_listings s
FULL OUTER JOIN rent_latest_listings r
  USING (city_pl, lat_grid, long_grid)
ORDER BY city_pl;
