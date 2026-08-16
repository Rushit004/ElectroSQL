-- ============================================================
--  05. EDA — MULTIVARIATE ANALYSIS
--  Three-way relationship: how price and MRP co-vary,
--  broken down by sub category.
--  Run this after 04_eda_bivariate.sql.
-- ============================================================

SELECT
    `sub category`,
    ROUND(
        SUM(
            (price - (SELECT AVG(price) FROM electronic))
          * (MRP   - (SELECT AVG(MRP)   FROM electronic))
        ) / (COUNT(*) - 1), 2
    ) AS 'Covariance'
FROM electronic
GROUP BY `sub category`;