-- ============================================================
--  04. EDA — BIVARIATE ANALYSIS
--  Relationships between two columns: numerical/numerical
--  (rating vs. reviews) and categorical/categorical +
--  categorical/numerical (brand vs. sub category, brand vs. price).
--  Run this after 03_eda_univariate.sql.
-- ============================================================

-- ------------------------------------------------------------
-- 4.1  NUMERICAL / NUMERICAL — average_rating vs. reviews_count
-- ------------------------------------------------------------
SELECT reviews_count, average_rating
FROM electronic;

-- Covariance
SELECT ROUND(
    SUM(
        (average_rating - (SELECT AVG(average_rating) FROM electronic))
      * (reviews_count  - (SELECT AVG(reviews_count)  FROM electronic))
    ) / (COUNT(*) - 1), 2
) AS 'Covariance'
FROM electronic;

-- Correlation
SELECT ROUND(
    (
        SUM(
            (average_rating - (SELECT AVG(average_rating) FROM electronic))
          * (reviews_count  - (SELECT AVG(reviews_count)  FROM electronic))
        ) / (COUNT(*) - 1)
    ) / (STD(average_rating) * STD(reviews_count)), 2
) AS 'Corelation'
FROM electronic;

-- Regression slope (average_rating as predictor of reviews_count)
SELECT ROUND(
    SUM(
        (average_rating - (SELECT AVG(average_rating) FROM electronic))
      * (reviews_count  - (SELECT AVG(reviews_count)  FROM electronic))
    )
    /
    SUM(POWER(average_rating - (SELECT AVG(average_rating) FROM electronic), 2)), 2
) AS slope
FROM electronic;


-- ------------------------------------------------------------
-- 4.2  CATEGORICAL / CATEGORICAL — brand vs. sub category
-- ------------------------------------------------------------
SELECT
    brand_name,
    COUNT(DISTINCT (`sub category`)) AS sectors
FROM electronic
GROUP BY brand_name
ORDER BY sectors DESC;


-- ------------------------------------------------------------
-- 4.3  NUMERICAL / CATEGORICAL — price spread by brand
-- ------------------------------------------------------------
SELECT
    brand_name,
    ROUND(MIN(price), 2) AS 'MIN',
    ROUND(MAX(price), 2) AS 'MAX',
    ROUND(AVG(price), 2) AS 'AVERAGE',
    ROUND(STD(price), 2) AS 'STD'
FROM electronic
GROUP BY brand_name
ORDER BY brand_name ASC;