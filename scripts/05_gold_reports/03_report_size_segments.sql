-- Purpose is to build a reporting view comparing sale and rent volume, median prices, and rental yield across apartment size segments.

CREATE OR REPLACE VIEW `apartment-price-515315.gold.report_size_segments` AS
WITH sales_agg AS (
  SELECT
    CASE
      WHEN square_meters < 35 THEN 'Studio'
      WHEN square_meters < 55 THEN 'Compact'
      WHEN square_meters <= 80 THEN 'Family'
      ELSE 'Large'
    END AS size_segment,
    COUNT(DISTINCT listing_id) AS sale_listings_cnt,
    SUM(COUNT(DISTINCT listing_id)) OVER () AS total_num_sales,
    ROUND(AVG(price_pln), 2) AS avg_sale_price_pln,
    ROUND(AVG(price_per_m2), 2) AS avg_sale_price_per_m2,
    ROUND(APPROX_QUANTILES(price_per_m2, 2)[OFFSET(1)], 2) AS sale_median_price_per_m2,
    ROUND(APPROX_QUANTILES(price_pln, 2)[OFFSET(1)], 2) AS sale_median_price
  FROM `apartment-price-515315.gold.fact_sales`
  GROUP BY size_segment
),
rent_agg AS (
  SELECT
    CASE
      WHEN square_meters < 35 THEN 'Studio'
      WHEN square_meters < 55 THEN 'Compact'
      WHEN square_meters <= 80 THEN 'Family'
      ELSE 'Large'
    END AS size_segment,
    COUNT(DISTINCT listing_id) AS rent_listings_cnt,
    SUM(COUNT(DISTINCT listing_id)) OVER () AS total_num_rent,
    ROUND(AVG(price_pln), 2) AS avg_rent_price_pln,
    ROUND(AVG(price_per_m2), 2) AS avg_rent_price_per_m2,
    ROUND(APPROX_QUANTILES(price_per_m2, 2)[OFFSET(1)], 2) AS rent_median_price_per_m2,
    ROUND(APPROX_QUANTILES(price_pln, 2)[OFFSET(1)], 2) AS rent_median_price
  FROM `apartment-price-515315.gold.fact_rent`
  GROUP BY size_segment
)
SELECT
  COALESCE(s.size_segment, r.size_segment) AS size_segment,
  s.sale_listings_cnt,
  r.rent_listings_cnt,
  s.sale_median_price_per_m2,
  r.rent_median_price_per_m2,
  ROUND(SAFE_DIVIDE(r.rent_median_price_per_m2 * 12, s.sale_median_price_per_m2) * 100, 2) AS gross_rental_yield_pct,
  ROUND(SAFE_DIVIDE(s.sale_median_price_per_m2, (r.rent_median_price_per_m2 * 12)), 2) AS payback_years,
  ROUND(SAFE_DIVIDE(s.sale_listings_cnt, s.total_num_sales) * 100, 2) AS sale_listings_pct,
  ROUND(SAFE_DIVIDE(r.rent_listings_cnt, r.total_num_rent) * 100, 2) AS rent_listings_pct
FROM sales_agg s
FULL OUTER JOIN rent_agg r
  ON s.size_segment = r.size_segment
ORDER BY s.sale_listings_cnt DESC, r.rent_listings_cnt DESC;
