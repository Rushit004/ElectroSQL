-- ============================================================
--  01. DATABASE SETUP & DATA LOAD
--  Creates the working database and loads the raw
--  ElectronicsData.csv into a single staging table.
-- ============================================================

CREATE DATABASE electronics;
USE electronics;

-- Sanity check: table should already exist with the correct
-- schema before running the LOAD DATA step below.
SELECT * FROM electronic;

-- ------------------------------------------------------------
-- Bulk-load the raw CSV
-- ------------------------------------------------------------
LOAD DATA INFILE 'E:/CampusX One/5 Real-World Data Analytics Projects/EDA using SQL/Dataset/ElectronicsData.csv'
INTO TABLE electronic
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

-- ------------------------------------------------------------
-- First look at the data: shape, column types, distinct values
-- ------------------------------------------------------------
DESCRIBE electronic;

SELECT DISTINCT `sub category` FROM electronic;-- ============================================================
--  01. DATABASE SETUP & DATA LOAD
--  Creates the working database and loads the raw
--  ElectronicsData.csv into a single staging table.
-- ============================================================


SELECT DISTINCT `sub category` FROM electronic;