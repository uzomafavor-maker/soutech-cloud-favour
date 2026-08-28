-- =====================================================================
-- SOUTECH VENTURES | Intern Cloud Programme
-- Project 02 - Public Data Analysis Dashboard
--
-- QUESTION:
--   How has internet penetration in Nigeria changed from 2010 to 2022,
--   and how does it compare to Ghana, Kenya and South Africa?
--
-- Dataset : bigquery-public-data.world_bank_wdi
-- Indicator: IT.NET.USER.ZS  (Individuals using the Internet, % of population)
-- Author  : <YOUR NAME>
-- =====================================================================


-- ---------------------------------------------------------------------
-- QUERY 0a - VERIFY THE TABLES EXIST.  Run this FIRST.
-- INFORMATION_SCHEMA queries read metadata only: 0 bytes billed, free.
-- The assignment doc warns that table names change. Do not trust any
-- list, including mine. Confirm it yourself.
-- ---------------------------------------------------------------------
SELECT table_name
FROM `bigquery-public-data.world_bank_wdi.INFORMATION_SCHEMA.TABLES`
ORDER BY table_name;


-- ---------------------------------------------------------------------
-- QUERY 0b - VERIFY THE COLUMN NAMES. Also free.
-- If the table below is not called `indicators_data`, change the
-- table_name filter to whatever Query 0a actually returned.
-- ---------------------------------------------------------------------
SELECT column_name, data_type
FROM `bigquery-public-data.world_bank_wdi.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'indicators_data'
ORDER BY ordinal_position;


-- ---------------------------------------------------------------------
-- QUERY 1 - SANITY CHECK. Ten rows. Look at them before going further.
-- CHECK THE VALIDATOR (top right of the editor) BEFORE PRESSING RUN.
-- If it reports gigabytes, stop and re-read your WHERE clause.
-- ---------------------------------------------------------------------
SELECT
  country_name,
  year,
  value AS internet_users_pct
FROM `bigquery-public-data.world_bank_wdi.indicators_data`
WHERE indicator_code = 'IT.NET.USER.ZS'
  AND country_name = 'Nigeria'
ORDER BY year DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- QUERY 2 - THE DATA GAP AUDIT. Run this and WRITE DOWN THE ANSWER.
--
-- Real data has holes. Countries stop reporting, indicators get
-- redefined. This query counts how many of the 13 years 2010-2022
-- each country actually reported, and how many are null.
--
-- Being straight about this in your README is worth marks. Quietly
-- filtering the gaps out and saying nothing is what a marker looks for.
-- ---------------------------------------------------------------------
SELECT
  country_name,
  COUNT(*)                                    AS years_present,
  COUNTIF(value IS NULL)                      AS years_null,
  MIN(year)                                   AS first_year,
  MAX(year)                                   AS last_year
FROM `bigquery-public-data.world_bank_wdi.indicators_data`
WHERE indicator_code = 'IT.NET.USER.ZS'
  AND country_name IN ('Nigeria', 'Ghana', 'Kenya', 'South Africa')
  AND year BETWEEN 2010 AND 2022
GROUP BY country_name
ORDER BY country_name;


-- ---------------------------------------------------------------------
-- QUERY 3 - THE MAIN ANALYSIS QUERY.
--
-- >>> THIS IS THE ONE YOU SAVE AS A TABLE. <<<
-- Run it, then click SAVE RESULTS > BigQuery table
-- and save it to:  soutech_analysis.internet_penetration_west_africa
--
-- Note there is no SELECT *. Three named columns only. BigQuery is a
-- columnar store, so the columns you do not name are genuinely free.
-- ---------------------------------------------------------------------
SELECT
  country_name,
  year,
  ROUND(value, 2) AS internet_users_pct
FROM `bigquery-public-data.world_bank_wdi.indicators_data`
WHERE indicator_code = 'IT.NET.USER.ZS'
  AND country_name IN ('Nigeria', 'Ghana', 'Kenya', 'South Africa')
  AND year BETWEEN 2010 AND 2022
  AND value IS NOT NULL
ORDER BY country_name, year;


-- ---------------------------------------------------------------------
-- QUERY 4 - THE HEADLINE NUMBER for your scorecard and your
-- one-sentence finding. Run it and write the answer on paper.
--
-- Gives you, per country: the earliest reported %, the latest
-- reported %, and the change in percentage points between them.
-- ---------------------------------------------------------------------
WITH bounded AS (
  SELECT
    country_name,
    year,
    value,
    FIRST_VALUE(value) OVER (
      PARTITION BY country_name ORDER BY year
    ) AS first_val,
    FIRST_VALUE(value) OVER (
      PARTITION BY country_name ORDER BY year DESC
    ) AS last_val,
    FIRST_VALUE(year) OVER (
      PARTITION BY country_name ORDER BY year
    ) AS first_yr,
    FIRST_VALUE(year) OVER (
      PARTITION BY country_name ORDER BY year DESC
    ) AS last_yr
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'IT.NET.USER.ZS'
    AND country_name IN ('Nigeria', 'Ghana', 'Kenya', 'South Africa')
    AND year BETWEEN 2010 AND 2022
    AND value IS NOT NULL
)
SELECT DISTINCT
  country_name,
  first_yr,
  ROUND(first_val, 2)             AS pct_at_start,
  last_yr,
  ROUND(last_val, 2)              AS pct_at_end,
  ROUND(last_val - first_val, 2)  AS change_in_percentage_points
FROM bounded
ORDER BY change_in_percentage_points DESC;


-- =====================================================================
-- A NOTE ON WHAT THIS DATA DOES AND DOES NOT SHOW
--
-- IT.NET.USER.ZS is the percentage of individuals who used the
-- internet in the last three months, from household surveys and
-- national regulator returns. It is a self-reported usage figure,
-- not a measure of connection quality, affordability, or how often
-- someone gets online.
--
-- Two country lines rising together does not mean one caused the
-- other. Describe what the data shows. Be careful what you claim
-- it explains.
-- =====================================================================
