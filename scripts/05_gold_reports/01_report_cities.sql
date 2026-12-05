-- Purpose is to build a city-level reporting view combining sale and rent medians, market shares, gross rental yield, and payback years.

CREATE OR REPLACE VIEW `apartment-price-515315.gold.report_cities` AS
WITH sales_agg AS (
  SELECT
    city_key,
    COUNT(DISTINCT listing_id) AS sale_listings_cnt,
    ROUND(AVG(price_pln), 2) AS avg_sale_price_pln,
    ROUND(AVG(price_per_m2), 2) AS avg_sale_price_per_m2,
    ROUND(APPROX_QUANTILES(price_per_m2, 2)[OFFSET(1)], 2) AS sale_median_price_per_m2,
    ROUND(APPROX_QUANTILES(price_pln, 2)[OFFSET(1)], 2) AS sale_median_price,
    SUM(COUNT(DISTINCT listing_id)) OVER () AS total_num_sales
  FROM `apartment-price-515315.gold.fact_sales`
  GROUP BY city_key
),
rent_agg AS (
  SELECT
    city_key,
    COUNT(DISTINCT listing_id) AS rent_listings_cnt,
    ROUND(AVG(price_pln), 2) AS avg_rent_price_pln,
    ROUND(AVG(price_per_m2), 2) AS avg_rent_price_per_m2,
    ROUND(APPROX_QUANTILES(price_per_m2, 2)[OFFSET(1)], 2) AS rent_median_price_per_m2,
    ROUND(APPROX_QUANTILES(price_pln, 2)[OFFSET(1)], 2) AS rent_median_price,
    SUM(COUNT(DISTINCT listing_id)) OVER () AS total_num_rent
  FROM `apartment-price-515315.gold.fact_rent`
  GROUP BY city_key
)
SELECT
  c.city_key,
  c.city_pl,
  c.voivodeship,
  c.market_tier,
  c.city_lat,
  c.city_long,
  s.sale_listings_cnt,
  r.rent_listings_cnt,
  ROUND(SAFE_DIVIDE(s.sale_listings_cnt, s.total_num_sales) * 100, 2) AS sale_listings_pct,
  ROUND(SAFE_DIVIDE(r.rent_listings_cnt, r.total_num_rent) * 100, 2) AS rent_listings_pct,
  s.avg_sale_price_pln,
  s.sale_median_price,
  s.avg_sale_price_per_m2,
  s.sale_median_price_per_m2,
  r.avg_rent_price_pln,
  r.rent_median_price,
  r.avg_rent_price_per_m2,
  r.rent_median_price_per_m2,
  ROUND(SAFE_DIVIDE(r.rent_median_price_per_m2 * 12, s.sale_median_price_per_m2) * 100, 2) AS gross_rental_yield_pct,
  ROUND(SAFE_DIVIDE(s.sale_median_price_per_m2, (r.rent_median_price_per_m2 * 12)), 2) AS payback_years,
  ROUND(SAFE_DIVIDE(s.sale_listings_cnt, r.rent_listings_cnt), 2) AS sale_to_rent_ratio,
  CAST(ROUND(s.sale_listings_cnt * s.avg_sale_price_pln, 0) AS INT64) AS est_market_value_pln
FROM `apartment-price-515315.gold.dim_cities` c
LEFT JOIN sales_agg s
  ON c.city_key = s.city_key
LEFT JOIN rent_agg r
  ON c.city_key = r.city_key
ORDER BY c.city_key;
