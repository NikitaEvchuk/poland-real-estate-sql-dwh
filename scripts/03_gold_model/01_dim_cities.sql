-- Purpose is to create the cities dimension table with Polish names, voivodeships, market tiers, and average coordinates.

CREATE OR REPLACE TABLE `apartment-price-515315.gold.dim_cities` AS
WITH cities_base AS (
  SELECT
    ROW_NUMBER() OVER (ORDER BY city) AS city_key,
    city,
    city_pl,
    voivodeship,
    market_tier
  FROM UNNEST([
    STRUCT('Bialystok' AS city, 'Białystok' AS city_pl, 'Podlaskie' AS voivodeship, 'Tier 3 (Regional)' AS market_tier),
    STRUCT('Bydgoszcz',         'Bydgoszcz',            'Kujawsko-Pomorskie',       'Tier 3 (Regional)'),
    STRUCT('Czestochowa',       'Częstochowa',          'Śląskie',                  'Tier 3 (Regional)'),
    STRUCT('Gdansk',            'Gdańsk',               'Pomorskie',                'Tier 2 (Major Hub)'),
    STRUCT('Gdynia',            'Gdynia',               'Pomorskie',                'Tier 3 (Regional)'),
    STRUCT('Katowice',          'Katowice',             'Śląskie',                  'Tier 2 (Major Hub)'),
    STRUCT('Krakow',            'Kraków',               'Małopolskie',              'Tier 2 (Major Hub)'),
    STRUCT('Lodz',              'Łódź',                 'Łódzkie',                  'Tier 2 (Major Hub)'),
    STRUCT('Lublin',            'Lublin',               'Lubelskie',                'Tier 3 (Regional)'),
    STRUCT('Poznan',            'Poznań',               'Wielkopolskie',            'Tier 2 (Major Hub)'),
    STRUCT('Radom',             'Radom',                'Mazowieckie',              'Tier 3 (Regional)'),
    STRUCT('Rzeszow',           'Rzeszów',              'Podkarpackie',             'Tier 3 (Regional)'),
    STRUCT('Szczecin',          'Szczecin',             'Zachodniopomorskie',       'Tier 3 (Regional)'),
    STRUCT('Warszawa',          'Warszawa',             'Mazowieckie',              'Tier 1 (Capital)'),
    STRUCT('Wroclaw',           'Wrocław',              'Dolnośląskie',             'Tier 2 (Major Hub)')
  ])
)
SELECT
  c.city_key,
  c.city,
  c.city_pl,
  c.voivodeship,
  c.market_tier,
  ROUND(AVG(s.latitude), 4) AS city_lat,
  ROUND(AVG(s.longitude), 4) AS city_long
FROM cities_base c
LEFT JOIN `apartment-price-515315.silver.sale_listings` s
  ON s.city = c.city
GROUP BY
  c.city_key,
  c.city,
  c.city_pl,
  c.voivodeship,
  c.market_tier
ORDER BY c.city_key;
