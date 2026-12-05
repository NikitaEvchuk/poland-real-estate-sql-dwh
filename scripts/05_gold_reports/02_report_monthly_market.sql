-- Purpose is to build a monthly city-level view tracking sale and rent price trends and month-over-month percentage changes.

CREATE OR REPLACE VIEW `apartment-price-515315.gold.report_monthly_market` AS
WITH sales_agg AS (
  SELECT
    s.snapshot_month,
    c.city_pl,
    COUNT(DISTINCT s.listing_id) AS sale_listings_cnt,
    ROUND(AVG(s.price_pln), 2) AS avg_sale_price_pln,
    ROUND(AVG(s.price_per_m2), 2) AS avg_sale_price_per_m2,
    ROUND(APPROX_QUANTILES(s.price_per_m2, 2)[OFFSET(1)], 2) AS sale_median_price_per_m2,
    ROUND(APPROX_QUANTILES(s.price_pln, 2)[OFFSET(1)], 2) AS sale_median_price,
    ROUND(LAG(AVG(s.price_per_m2)) OVER (PARTITION BY c.city_pl ORDER BY s.snapshot_month), 2) AS sale_prev_month
  FROM `apartment-price-515315.gold.fact_sales` s
  JOIN `apartment-price-515315.gold.dim_cities` c
    ON s.city_key = c.city_key
  GROUP BY s.snapshot_month, c.city_pl
),
rent_agg AS (
  SELECT
    r.snapshot_month,
    c.city_pl,
    COUNT(DISTINCT r.listing_id) AS rent_listings_cnt,
    ROUND(AVG(r.price_pln), 2) AS avg_rent_price_pln,
    ROUND(AVG(r.price_per_m2), 2) AS avg_rent_price_per_m2,
    ROUND(APPROX_QUANTILES(r.price_per_m2, 2)[OFFSET(1)], 2) AS rent_median_price_per_m2,
    ROUND(APPROX_QUANTILES(r.price_pln, 2)[OFFSET(1)], 2) AS rent_median_price,
    ROUND(LAG(AVG(r.price_per_m2)) OVER (PARTITION BY c.city_pl ORDER BY r.snapshot_month), 2) AS rent_prev_month
  FROM `apartment-price-515315.gold.fact_rent` r
  JOIN `apartment-price-515315.gold.dim_cities` c
    ON r.city_key = c.city_key
  GROUP BY r.snapshot_month, c.city_pl
)
SELECT
  snapshot_month,
  city_pl,
  s.sale_listings_cnt,
  s.sale_median_price_per_m2,
  s.avg_sale_price_per_m2,
  s.sale_prev_month,
  ROUND(SAFE_DIVIDE(s.avg_sale_price_per_m2 - s.sale_prev_month, s.sale_prev_month) * 100, 2) AS sale_mom_change,
  r.rent_listings_cnt,
  r.rent_median_price_per_m2,
  r.avg_rent_price_per_m2,
  r.rent_prev_month,
  ROUND(SAFE_DIVIDE(r.avg_rent_price_per_m2 - r.rent_prev_month, r.rent_prev_month) * 100, 2) AS rent_mom_change
FROM sales_agg s
FULL OUTER JOIN rent_agg r
  USING (snapshot_month, city_pl)
ORDER BY city_pl, snapshot_month;
