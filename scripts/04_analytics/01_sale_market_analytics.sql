-- Purpose is to explore sale market trends, cumulative new listings, moving averages, MoM changes, market shares, and apartment segments.

SELECT
  s.snapshot_month,
  c.city_key,
  c.city_pl,
  c.market_tier,
  ROUND(AVG(s.price_per_m2), 2) AS avg_price_per_m2,
  ROUND(APPROX_QUANTILES(s.price_per_m2, 2)[OFFSET(1)], 2) AS median_price_per_m2,
  COUNT(DISTINCT s.listing_id) AS total_listings
FROM `apartment-price-515315.gold.fact_sales` s
LEFT JOIN `apartment-price-515315.gold.dim_cities` c
  ON s.city_key = c.city_key
GROUP BY
  s.snapshot_month,
  c.city_key,
  c.city_pl,
  c.market_tier
ORDER BY s.snapshot_month, c.city_key;

WITH first_listing AS (
  SELECT
    listing_id,
    MIN(snapshot_month) AS first_listing_month
  FROM `apartment-price-515315.gold.fact_sales`
  GROUP BY listing_id
),
number_new_listing AS (
  SELECT
    first_listing_month,
    COUNT(*) AS new_listings
  FROM first_listing
  GROUP BY first_listing_month
)
SELECT
  first_listing_month,
  new_listings,
  SUM(new_listings) OVER (ORDER BY first_listing_month) AS cumulative_new_listings
FROM number_new_listing
ORDER BY first_listing_month;

WITH avg_month AS (
  SELECT
    snapshot_month,
    ROUND(AVG(price_per_m2), 2) AS avg_price_per_m2
  FROM `apartment-price-515315.gold.fact_sales`
  GROUP BY snapshot_month
)
SELECT
  snapshot_month,
  avg_price_per_m2,
  ROUND(
    AVG(avg_price_per_m2) OVER (
      ORDER BY snapshot_month
      ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ),
    2
  ) AS moving_avg_price_per_m2
FROM avg_month
ORDER BY snapshot_month;

WITH avg_current_month AS (
  SELECT
    c.city_pl,
    s.snapshot_month,
    ROUND(AVG(s.price_per_m2), 2) AS current_price_m2
  FROM `apartment-price-515315.gold.fact_sales` s
  LEFT JOIN `apartment-price-515315.gold.dim_cities` c
    ON s.city_key = c.city_key
  GROUP BY c.city_pl, s.snapshot_month
),
avg_per_city AS (
  SELECT
    city_pl,
    snapshot_month,
    current_price_m2,
    ROUND(AVG(current_price_m2) OVER (PARTITION BY city_pl), 2) AS avg_city_price_m2,
    LAG(current_price_m2) OVER (PARTITION BY city_pl ORDER BY snapshot_month) AS prev_month
  FROM avg_current_month
)
SELECT
  city_pl,
  snapshot_month,
  avg_city_price_m2,
  current_price_m2,
  CASE
    WHEN current_price_m2 > avg_city_price_m2 THEN 'Above Avg'
    WHEN current_price_m2 < avg_city_price_m2 THEN 'Below Avg'
    WHEN avg_city_price_m2 IS NULL THEN NULL
    ELSE 'Same Avg'
  END AS avg_change,
  prev_month,
  ROUND(SAFE_DIVIDE(current_price_m2 - prev_month, prev_month) * 100, 2) AS mom_pct,
  CASE
    WHEN current_price_m2 > prev_month THEN 'Increase'
    WHEN current_price_m2 < prev_month THEN 'Decrease'
    WHEN prev_month IS NULL THEN NULL
    ELSE 'No Change'
  END AS mom_change
FROM avg_per_city
ORDER BY city_pl, snapshot_month;

WITH city_listings AS (
  SELECT
    c.city_pl,
    COUNT(DISTINCT s.listing_id) AS number_of_listings
  FROM `apartment-price-515315.gold.fact_sales` s
  LEFT JOIN `apartment-price-515315.gold.dim_cities` c
    ON s.city_key = c.city_key
  GROUP BY c.city_pl
)
SELECT
  city_pl,
  number_of_listings,
  SUM(number_of_listings) OVER () AS total_listings,
  ROUND(SAFE_DIVIDE(number_of_listings, SUM(number_of_listings) OVER ()) * 100, 2) AS part_of_whole
FROM city_listings
ORDER BY part_of_whole DESC;

WITH property_type_count AS (
  SELECT
    property_type,
    COUNT(DISTINCT listing_id) AS number_of_property
  FROM `apartment-price-515315.gold.fact_sales`
  GROUP BY property_type
)
SELECT
  property_type,
  number_of_property,
  ROUND(SAFE_DIVIDE(number_of_property, SUM(number_of_property) OVER ()) * 100, 2) AS part_of_whole
FROM property_type_count
ORDER BY part_of_whole DESC;

WITH segmented_on_meters AS (
  SELECT
    listing_id,
    CASE
      WHEN square_meters < 35 THEN 'Studio'
      WHEN square_meters < 55 THEN 'Compact'
      WHEN square_meters <= 80 THEN 'Family'
      ELSE 'Large'
    END AS size_segment,
    price_per_m2
  FROM `apartment-price-515315.gold.fact_sales`
)
SELECT
  size_segment,
  ROUND(AVG(price_per_m2), 2) AS avg_price_per_m2,
  COUNT(DISTINCT listing_id) AS count_listings
FROM segmented_on_meters
GROUP BY size_segment
ORDER BY avg_price_per_m2 DESC;

WITH listing_lifespan AS (
  SELECT
    city_key,
    listing_id,
    COUNT(DISTINCT snapshot_month) AS month_on_market,
    AVG(price_per_m2) AS avg_price_per_m2
  FROM `apartment-price-515315.gold.fact_sales`
  GROUP BY city_key, listing_id
),
avg_for_city AS (
  SELECT
    city_key,
    listing_id,
    month_on_market,
    avg_price_per_m2,
    AVG(avg_price_per_m2) OVER (PARTITION BY city_key) AS city_avg_price_m2
  FROM listing_lifespan
),
segmented_status AS (
  SELECT
    city_key,
    CASE
      WHEN month_on_market = 1 THEN 'New'
      WHEN month_on_market BETWEEN 2 AND 3 THEN '2-3 mo.'
      WHEN month_on_market >= 4 AND avg_price_per_m2 > city_avg_price_m2 THEN 'Overpriced'
      WHEN month_on_market >= 4 THEN '4+ mo.'
      ELSE 'Other'
    END AS status_on_market
  FROM avg_for_city
)
SELECT
  c.city_pl,
  s.status_on_market,
  COUNT(*) AS count_listings
FROM segmented_status s
JOIN `apartment-price-515315.gold.dim_cities` c
  ON s.city_key = c.city_key
GROUP BY c.city_pl, s.status_on_market
ORDER BY c.city_pl, s.status_on_market;
