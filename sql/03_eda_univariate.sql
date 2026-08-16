-- ============================================================
--  03. EDA — UNIVARIATE ANALYSIS
--  Single-column analysis: nulls, spread, percentiles,
--  outliers, and category distributions on the cleaned table.
--  Run this after 02_data_cleaning.sql.
-- ============================================================

-- ------------------------------------------------------------
-- 3.1  NUMERICAL — price
-- ------------------------------------------------------------

-- Null check
SELECT COUNT(*) FROM electronic
WHERE price IS NULL;

-- Central tendency & spread
SELECT
    MIN(price) AS 'MIN',
    MAX(price) AS 'MAX',
    AVG(price) AS 'AVERAGE',
    STD(price) AS 'STD'
FROM electronic;

-- ------------------------------------------------------------
-- Percentiles via PERCENT_RANK, wrapped in a reusable
-- stored procedure so any percentile can be queried on demand
-- ------------------------------------------------------------
SELECT MAX(Percentile)
FROM (
    SELECT price, ROUND(PERCENT_RANK() OVER (ORDER BY price), 2) AS 'Percentile'
    FROM electronic
) k
GROUP BY price;

DELIMITER $$
CREATE PROCEDURE get_price_by_percentile(
    IN  percentilevalue DECIMAL(3, 2),
    OUT price_limit      DECIMAL(10, 2)
)
BEGIN
    SELECT MAX(price)
    INTO price_limit
    FROM (
        SELECT price, ROUND(PERCENT_RANK() OVER (ORDER BY price), 2) AS 'Percentile'
        FROM electronic
    ) k
    WHERE percentile = percentilevalue;
END $$
DELIMITER ;

CALL get_price_by_percentile(0.25, @q1);
CALL get_price_by_percentile(0.50, @q2);
-- NOTE: this calls the 73rd percentile, not the 75th — if you
-- want the standard Q1/median/Q3 quartile split, this should
-- likely be 0.75. Left as-is here; verify which was intended.
CALL get_price_by_percentile(0.73, @q3);

-- NOTE: this selects @q2 twice — the "Quater 3" column should
-- likely reference @q3 instead. Left as-is here; verify which
-- was intended.
SELECT @q1 AS 'Quater 1', @q2 AS 'Quater 2', @q2 AS 'Quater 3';

-- ------------------------------------------------------------
-- Outliers via the IQR rule
-- ------------------------------------------------------------
SELECT * FROM electronic
WHERE price < (@q1 - 1.5 * (@q3 - @q1))
   OR price > (@q3 + 1.5 * (@q3 - @q1));

-- ------------------------------------------------------------
-- Distribution — price bucketed into a histogram
-- ------------------------------------------------------------
SELECT buckets, COUNT(*)
FROM (
    SELECT
        price,
        CASE
            WHEN price BETWEEN 0    AND 500  THEN '0-0.5k'
            WHEN price BETWEEN 501  AND 1500 THEN '0.5k-1.5k'
            WHEN price BETWEEN 1501 AND 3000 THEN '1.5k-3.0k'
            WHEN price BETWEEN 3001 AND 6000 THEN '3k-6k'
            ELSE '>6k'
        END AS 'buckets'
    FROM electronic
) k
GROUP BY buckets;


-- ------------------------------------------------------------
-- 3.2  CATEGORICAL — sub category
-- ------------------------------------------------------------

-- Null check
SELECT COUNT(*) FROM electronic
WHERE `sub category` IS NULL;

-- Distribution
SELECT `sub category`, COUNT(*)
FROM electronic
GROUP BY `sub category`
ORDER BY COUNT(*) DESC;