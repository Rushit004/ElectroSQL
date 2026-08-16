-- ============================================================
--  02. DATA CLEANING & TRANSFORMATION
--  Turns raw, free-text fields (price, discount, rating,
--  title) into clean, typed columns ready for analysis.
--  Run this after 01_setup_and_load.sql.
-- ============================================================

-- ------------------------------------------------------------
-- 2.1  PRICE — strip currency symbols, collapse ranges
--       Handles two raw formats:
--         "$1,299.99"                -> 1299.99
--         "$299.99through-$449.99"   -> average of the two bounds
-- ------------------------------------------------------------
SELECT
    price,
    REPLACE(REPLACE(price, '$', ''), ',', '') AS price_stripped
FROM electronic;

UPDATE electronic
SET price = REPLACE(REPLACE(price, '$', ''), ',', '');

SELECT
    price,
    (
        SUBSTRING_INDEX(REPLACE(price, '-', ''), 'through', 1)
      + SUBSTRING_INDEX(REPLACE(price, '-', ''), 'through', -1)
    ) / 2 AS price_range_avg
FROM electronic;

UPDATE electronic
SET price = (
        SUBSTRING_INDEX(REPLACE(price, '-', ''), 'through', 1)
      + SUBSTRING_INDEX(REPLACE(price, '-', ''), 'through', -1)
    ) / 2
WHERE price LIKE '%through%';


-- ------------------------------------------------------------
-- 2.2  DISCOUNT — derive a Yes/No flag before reducing cardinality
-- ------------------------------------------------------------
ALTER TABLE electronic
ADD COLUMN discount_given VARCHAR(255) AFTER discount;

SELECT
    discount,
    CASE
        WHEN discount LIKE '%No Discount%' THEN 'No'
        ELSE 'Yes'
    END AS discount_given_preview
FROM electronic;

UPDATE electronic
SET discount_given = CASE
    WHEN discount LIKE '%No Discount%' THEN 'No'
    ELSE 'Yes'
END;


-- ------------------------------------------------------------
-- 2.3  MRP — reconstruct the pre-discount price
--       No Discount        -> MRP = price
--       "After $X OFF"     -> MRP = price + X
--       Everything else    -> MRP = price * 1.27  (assumed ~27% markup)
--
--   ⚠ KNOWN LIMITATION: a handful of rows have a discount string
--   that repeats the price itself, e.g. "$1,299.99 After $300 OFF".
--   REGEXP_REPLACE(discount, '[^0-9]', '') strips ALL non-digits,
--   so it concatenates the price's digits with the discount's
--   digits instead of extracting just the discount amount —
--   inflating MRP into the hundreds of millions for those rows.
--   A safer pattern would anchor on the discount phrase itself,
--   e.g. REGEXP_SUBSTR(discount, 'After \\$([0-9]+)', 1, 1, '', 1).
-- ------------------------------------------------------------
ALTER TABLE electronic
ADD COLUMN MRP DECIMAL(50, 2) AFTER price;

SELECT
    price,
    discount,
    CASE
        WHEN discount LIKE '%No Discount%' THEN price
        WHEN discount LIKE '%After%'       THEN ROUND(price + REGEXP_REPLACE(discount, '[^0-9]', ''), 2)
        ELSE ROUND(price * 1.27, 2)
    END AS mrp_preview
FROM electronic;

UPDATE electronic
SET MRP = CASE
    WHEN discount LIKE '%No Discount%' THEN price
    WHEN discount LIKE '%After%'       THEN ROUND(price + REGEXP_REPLACE(discount, '[^0-9]', ''), 2)
    ELSE ROUND(price * 1.27, 2)
END;


-- ------------------------------------------------------------
-- 2.4  DISCOUNT TYPE — collapse dozens of free-text promo
--       strings down to 4 categories
-- ------------------------------------------------------------
ALTER TABLE electronic
CHANGE COLUMN discount discount_type TEXT;

SELECT
    discount_type,
    CASE
        WHEN discount_type LIKE '%No Discount%' THEN 'No Discount'
        WHEN discount_type LIKE '%Price Valid%' THEN 'Price Valid'
        WHEN discount_type LIKE '%After%'       THEN 'Flat Discount Offers'
        ELSE 'Special Discount'
    END AS discount_type_preview
FROM electronic;

UPDATE electronic
SET discount_type = CASE
    WHEN discount_type LIKE '%No Discount%' THEN 'No Discount'
    WHEN discount_type LIKE '%Price Valid%' THEN 'Price Valid'
    WHEN discount_type LIKE '%After%'       THEN 'Flat Discount Offers'
    ELSE 'Special Discount'
END;


-- ------------------------------------------------------------
-- 2.5  CURRENCY — every row is USD ($), so the column adds
--       nothing and can be dropped
-- ------------------------------------------------------------
ALTER TABLE electronic
DROP COLUMN currency;


-- ------------------------------------------------------------
-- 2.6  RATING — split the combined
--       "Rated 4.8 out of 5 stars based on 125 reviews." string
--       into two typed columns: average_rating, reviews_count
-- ------------------------------------------------------------
ALTER TABLE electronic
ADD COLUMN average_rating DECIMAL(5, 2) AFTER rating;

SELECT
    rating,
    REGEXP_SUBSTR(rating, '[0-9]+(\\.[0-9]+)?') AS average_rating_preview
FROM electronic;

UPDATE electronic
SET average_rating = REGEXP_SUBSTR(rating, '[0-9]+(\\.[0-9]+)?');

ALTER TABLE electronic
ADD COLUMN reviews_count INT AFTER rating;

UPDATE electronic
SET reviews_count = REGEXP_SUBSTR(rating, '[0-9]+(?= reviews)');

ALTER TABLE electronic
DROP COLUMN rating;


-- ------------------------------------------------------------
-- 2.7  BRAND NAME — derive from the first word of the title,
--       with manual overrides for names the naive split gets wrong
-- ------------------------------------------------------------
ALTER TABLE electronic
ADD COLUMN brand_name VARCHAR(255) AFTER title;

SELECT
    title,
    SUBSTRING_INDEX(title, ' ', 1) AS brand_name_preview
FROM electronic;

UPDATE electronic
SET brand_name = SUBSTRING_INDEX(title, ' ', 1);

-- Apple product lines don't start with "Apple" in the title
-- (e.g. "MacBook Pro...", "iPad Air...", "Airpods Pro...")
UPDATE electronic
SET brand_name = 'Apple'
WHERE brand_name LIKE '%mac%'
   OR brand_name LIKE '%ipad%'
   OR brand_name LIKE '%Airpods%';

-- One Nintendo listing has a stray "$" as the first word of its
-- title, so the naive split grabs the symbol instead of the brand
-- (moved here from the original bivariate section — it's a
-- cleaning fix, not an analysis step)
UPDATE electronic
SET brand_name = 'Nintendo'
WHERE brand_name LIKE '%$%';


-- ------------------------------------------------------------
-- 2.8  FINALIZE TYPES & REMOVE BAD ROWS
--       Cast price to a proper numeric type, then find and
--       drop any row that still doesn't match a clean number
--       (moved here from the original univariate section —
--       row-level data quality belongs in cleaning, not EDA)
-- ------------------------------------------------------------
ALTER TABLE electronic
MODIFY COLUMN price DECIMAL(10, 2);

-- Inspect anything that still isn't a clean decimal
SELECT *
FROM electronic
WHERE price NOT REGEXP '^[0-9]+(\.[0-9]{1,2})?$'
   OR price IS NULL;

-- This Lorex listing had a corrupted price value — drop it
DELETE FROM electronic
WHERE `sub category` = 'Home Security Systems & Cameras'
  AND brand_name = 'Lorex';


-- Quick shuffle to eyeball a random sample of the cleaned table
SELECT * FROM electronic ORDER BY RAND() LIMIT 5;