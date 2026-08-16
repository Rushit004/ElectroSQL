CREATE DATABASE electronics;
USE electronics;


SELECT * FROM electronic;

LOAD DATA INFILE 'E:/CampusX One/5 Real-World Data Analytics Projects/EDA using SQL/Dataset/ElectronicsData.csv'
INTO TABLE electronic
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;


-- description of data

DESCRIBE electronic;

-- data cleaning

SELECT DISTINCT `sub category` FROM electronic;

-- price column
   -- handle $
   -- variable range(50 through 100)
   
SELECT price,REPLACE(REPLACE(price,'$',''),",","") FROM electronic;


UPDATE electronic
SET price = REPLACE(REPLACE(price,'$',''),",","");

-- through 

SELECT price,(SUBSTRING_INDEX(REPLACE(price,"-",""),"through",1)+SUBSTRING_INDEX(REPLACE(price,"-",""),"through",-1))/2 FROM electronic;

UPDATE electronic
SET price = (SUBSTRING_INDEX(REPLACE(price,"-",""),"through",1)+SUBSTRING_INDEX(REPLACE(price,"-",""),"through",-1))/2
WHERE price LIKE '%through%';


-- discount

ALTER TABLE electronic
ADD COLUMN discount_given VARCHAR(255) AFTER discount;

SELECT discount,
    CASE WHEN discount LIKE '%No Discount%' THEN 'No'
    ELSE 'Yes'
END
FROM electronic;

UPDATE electronic
SET discount_given = CASE WHEN discount LIKE '%No Discount%' THEN 'No'
                    ELSE 'Yes'
                    END;
SELECT * FROM electronic;

ALTER TABLE electronic
ADD COLUMN MRP DECIMAL(50,2) AFTER price;

SELECT price,discount,
CASE WHEN discount LIKE '%No Discount%' THEN price
     WHEN discount LIKE '%After%' THEN ROUND(price + regexp_replace(discount,'[^0-9]',''),2)
     ELSE ROUND(price*1.27,2)
END
FROM electronic;

UPDATE electronic
SET MRP = CASE WHEN discount LIKE '%No Discount%' THEN price
     WHEN discount LIKE '%After%' THEN ROUND(price + regexp_replace(discount,'[^0-9]',''),2)
     ELSE ROUND(price*1.27,2)
END;

-- reduce cardinality of discount
ALTER TABLE electronic
CHANGE COLUMN discount discount_type TEXT;

SELECT discount_type,
	CASE WHEN discount_type LIKE '%No Discount%' THEN 'No Discount'
         WHEN discount_type LIKE '%Price Valid%' THEN 'Price Valid'
         WHEN discount_type LIKE '%After%' THEN 'Flat Discount Offers'
         ELSE 'Special Discount'
	END
    FROM electronic;
    
    
UPDATE electronic
SET discount_type = CASE WHEN discount_type LIKE '%No Discount%' THEN 'No Discount'
						 WHEN discount_type LIKE '%Price Valid%' THEN 'Price Valid'
						 WHEN discount_type LIKE '%After%' THEN 'Flat Discount Offers'
						 ELSE 'Special Discount'
					END;
                        
-- drop currency column
ALTER TABLE electronic
DROP COLUMN currency;

-- rating
-- extract rating ,reviews
SELECT * FROM electronic;

ALTER TABLE electronic
ADD COLUMN average_rating DECIMAL(5,2) AFTER rating;

SELECT rating,regexp_substr(rating,'[0-9]+(\\.[0-9]+)?') FROM electronic; 

UPDATE electronic
SET average_rating = regexp_substr(rating,'[0-9]+(\\.[0-9]+)?');

-- reviews
ALTER TABLE electronic
ADD COLUMN reviews_count INT AFTER rating;

UPDATE electronic
SET reviews_count =  regexp_substr(rating,'[0-9]+(?= reviews)');

ALTER TABLE electronic
DROP COLUMN rating;

-- crate brand name from title
ALTER TABLE electronic
ADD COLUMN brand_name VARCHAR(255) AFTER title;

SELECT title,SUBSTRING_INDEX(title," ",1)
FROM electronic;

UPDATE electronic
SET brand_name = SUBSTRING_INDEX(title," ",1);

UPDATE electronic
SET brand_name = 'Apple' WHERE brand_name LIKE '%mac%' OR brand_name LIKE '%ipad%' OR brand_name LIKE '%Airpods%';




-- random data
SELECT * FROM electronic ORDER BY RAND() LIMIT 5;


-- EDA

-- univariaet analysis(Numerical Columns)
-- 1.Null values
SELECT COUNT(*) FROM electronic
WHERE PRICE IS NULL;
-- 2.min,max,avg,std

ALTER TABLE electronic
MODIFY COLUMN price DECIMAL(10,2);

SELECT * 
FROM electronic
WHERE price  NOT REGEXP '^[0-9]+(\.[0-9]{1,2})?$' OR price IS NULL;

DELETE FROM electronic
WHERE `sub category` = 'Home Security Systems & Cameras' AND brand_name = 'Lorex';


SELECT MIN(price) AS 'MIN',MAX(price) AS 'MAX',AVG(price) AS 'AVERAGE', STD(price) AS 'STD'
FROM electronic;

-- percentile

SELECT MAX(Percentile)
FROM (
SELECT price, ROUND(percent_rank() OVER(ORDER BY price),2)AS 'Percentile' FROM electronic
)k GROUP BY price


DELIMITER $$
CREATE PROCEDURE get_price_by_percentile(IN percentilevalue DECIMAL(3,2),OUT price_limit DECIMAL(10,2))
BEGIN

SELECT MAX(price)
INTO price_limit
FROM(
SELECT price, ROUND(percent_rank() OVER(ORDER BY price),2)AS 'Percentile' FROM electronic
)k
WHERE percentile = percentilevalue;
END $$
DELIMITER ;

CALL get_price_by_percentile(0.25,@q1);
CALL get_price_by_percentile(0.50,@q2);
CALL get_price_by_percentile(0.73,@q3);
SELECT @q1 AS 'Quater 1',@q2 AS 'Quater 2', @q2 AS 'Quater 3' ;

-- outliers

SELECT * FROM electronic
WHERE price < (@q1-1.5*(@q3-@q1)) OR price > (@q3+1.5*(@q3-@q1));

-- histogram

SELECT buckets,COUNT(*)
FROM (
SELECT price,
CASE 
     WHEN price BETWEEN 0 AND 500 THEN '0-0.5k'
     WHEN price BETWEEN 501 AND 1500 THEN '0.5k-1.5k'
     WHEN price BETWEEN 1501 AND 3000 THEN '1.5k-3.0k'
     WHEN price BETWEEN 3001 AND 6000 THEN '3k-6k'
     ELSE '>6k'
END AS 'buckets'
FROM electronic
)k
GROUP BY buckets;


-- categorical columns

-- 1.null values
SELECT COUNT(*) FROM electronic WHERE `sub category` IS NULL;
-- 2. hist
SELECT `sub category`,COUNT(*)
FROM electronic
GROUP BY `sub category`
ORDER BY COUNT(*) DESC; 

-- Bivariate Analysis
-- numerical columns

SELECT reviews_count,average_rating
FROM electronic;

-- covariance

SELECT ROUND(sum((average_rating - (SELECT AVG(average_rating) FROM electronic))*
       (reviews_count - (SELECT AVG(reviews_count) FROM electronic)))/(COUNT(*)-1 ),2)AS 'Covariance'
FROM electronic;

-- corelation
SELECT ROUND((sum((average_rating - (SELECT AVG(average_rating) FROM electronic))*
       (reviews_count - (SELECT AVG(reviews_count) FROM electronic)))/(COUNT(*)-1 ))/ (std(average_rating)*std(reviews_count)),2) AS 'Corelation'
FROM electronic;

-- slop
SELECT 
    ROUND(SUM((average_rating - (SELECT AVG(average_rating) FROM electronic)) *
	          (reviews_count - (SELECT AVG(reviews_count) FROM electronic)))
        /
        SUM(POWER(average_rating - (SELECT AVG(average_rating) FROM electronic),2)),2) AS slope
FROM electronic;

-- categorical/categorical


UPDATE electronic
SET brand_name = 'Nintendo' WHERE brand_name LIKE '%$%';

SELECT brand_name,COUNT(DISTINCT (`sub category`)) AS sectors
FROM electronic
GROUP BY  brand_name
ORDER BY sectors DESC;

-- numerical - categorical
SELECT brand_name,
       ROUND(MIN(price),2) AS 'MIN',
       ROUND(MAX(price),2) AS 'MAX',
       ROUND(AVG(price),2) AS 'AVERAGE',
       ROUND(STD(price),2) AS 'STD'
FROM electronic
GROUP BY brand_name
ORDER BY brand_name ASC;

-- multivariate analysis

SELECT `sub category`,ROUND(sum((price - (SELECT AVG(price) FROM electronic))*
       (mrp- (SELECT AVG(mrp) FROM electronic)))/(COUNT(*)-1 ),2)AS 'Covariance'
FROM electronic
GROUP BY `sub category`
