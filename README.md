<h1 align="center" style="font-size: 44px;">
  🔍 ElectroSQL
</h1>

<h1 align="center" style="font-size: 36px;">
  Electronics Marketplace EDA
</h1>

<div align="center">

[![MySQL](https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white)](https://www.mysql.com/)
[![Status](https://img.shields.io/badge/Status-Completed-success?style=for-the-badge)]()

</div>

<br/>

### *Every clean number, every percentile, every correlation — computed without leaving MySQL.*

A raw electronics-listing export is never actually clean: prices carry currency symbols and negotiated ranges, discounts are unstructured promo copy, and a rating is really two numbers glued into one sentence. Most walkthroughs untangle that mess in pandas — `.str.extract()`, `.describe()`, `.corr()` — and treat SQL as just the thing that hands data over to Python.

This project inverts that. Every step, from stripping a `$` sign to computing a correlation coefficient by hand, happens inside MySQL. Nothing gets handed to Python until the analysis is already done.

---

## 📖 Table of Contents

- [Why I Built This](#-why-i-built-this)
- [What's Covered](#-whats-covered)
- [Data Cleaning](#-data-cleaning)
- [Key Insights](#-key-insights)
- [Data Flow](#-data-flow)
- [SQL Logic](#️-sql-logic)
- [Concepts & Techniques](#️-concepts--techniques)
- [Project Structure](#️-project-structure)
- [Running the Analysis](#-running-the-analysis)
- [Design Notes](#-design-notes)
- [Reflection](#-reflection)
- [About the Author](#about-the-author)

---

## 🤔 Why I Built This

It's easy to lean on pandas without understanding what it's actually doing under the hood — call `.describe()` and get quartiles, call `.corr()` and get a correlation coefficient, no idea what formula ran. I wanted to remove that crutch entirely and see if a full EDA — cleaning, univariate, bivariate, multivariate — could be done with nothing but SQL: `REGEXP` functions instead of string methods, a window function and a stored procedure instead of `.quantile()`, and covariance/correlation/regression slope written out as raw `SUM`/`AVG` expressions instead of a one-line library call.

That constraint changes what the work actually teaches. Writing `REGEXP_REPLACE(discount, '[^0-9]', '')` to pull a discount amount out of free text, and then watching it silently break on a handful of rows, is a different kind of lesson than a pandas method just working. This project keeps that lesson in, rather than cleaning it up after the fact.

## ✨ What's Covered

- 🧹 **Data Cleaning** — currency stripping, `"$X through $Y"` range averaging, promo-text categorized into 4 discount types, a combined rating string split into two typed columns, brand names extracted from product titles
- 📈 **Univariate Analysis** — nulls, min/max/avg/std, percentiles via a reusable stored procedure, IQR-based outlier detection, histogram bucketing, category distributions
- 🔗 **Bivariate Analysis** — covariance, correlation, and regression slope written as raw SQL expressions (MySQL has no built-in `CORR()`), plus brand-vs-category and brand-vs-price breakdowns
- 🌐 **Multivariate Analysis** — price/MRP covariance grouped by sub-category
- ⚠️ **A documented limitation** — a regex-extraction bug that inflates MRP for a handful of rows, left in and flagged in-line rather than silently patched

---

## 🧹 Data Cleaning

| Column | Problem | Fix |
|---|---|---|
| `price` | `$` sign, thousands commas, `"$X through $Y"` ranges | stripped symbols, ranges averaged into a single number |
| `discount` | free-text promo strings | split into `discount_given` (Yes/No) and `discount_type` (4 categories) |
| `MRP` *(new)* | not present in source | derived: `price` if no discount, `price + flat amount` if "After $X OFF", else `price × 1.27` |
| `rating` | combined `"Rated 4.8 out of 5 stars based on 125 reviews."` string | split into `average_rating` + `reviews_count` via `REGEXP_SUBSTR` |
| `brand_name` *(new)* | not present in source | first word of `title`, with manual overrides for names the naive split gets wrong |
| — | 1 row: a Lorex listing had a corrupted price value | dropped |

> ⚠️ **Known limitation:** the flat-discount MRP formula pulls digits out of the `discount` string with `REGEXP_REPLACE(discount, '[^0-9]', '')`. For 4 rows where the discount field repeats the price (e.g. `"$1,299.99 After $300 OFF"`), this concatenates *all* the digits instead of just the discount amount — inflating MRP into the hundreds of millions for those rows. A stricter pattern anchored on the discount phrase itself would fix it; left as-is and documented rather than silently patched.

---

## 💡 Key Insights

- No-discount listings dominate the catalog (69%) — active promotions are the exception, not the norm.
- Rating and review count are essentially uncorrelated (r ≈ 0.12) — popularity by review volume isn't a proxy for satisfaction here.
- Price is heavily right-skewed: over 80% of listings sit under $1,500, but a long tail of premium laptops and TVs pulls the mean ($940.71) well above the median ($699.99).
- ~180 rows are the same product cross-listed under two sub-categories (e.g. a security camera under both "Home Security" and "Smart Home & Safety") — a real quirk of the source catalog, not a cleaning error.
- Sony has the widest price spread of any brand ($89.99–$7,999.99) — its catalog runs from budget accessories to premium TVs.

---

## 🧠 Data Flow

```
ElectronicsData.csv
        │
        ▼
01_setup_and_load.sql     (LOAD DATA INFILE → electronic)
        │
        ▼
02_data_cleaning.sql      (price, discount, MRP, rating, brand_name)
        │
        ▼
03_eda_univariate.sql ──► 04_eda_bivariate.sql ──► 05_eda_multivariate.sql
```

Each file only reads what the one before it produced — cleaning never depends on an EDA query, and multivariate analysis never depends on anything but the finished, clean table.

---

## 🗄️ SQL Logic

All SQL lives in [`sql/`](sql/), split by phase so each stage can be reviewed — or re-run — on its own:

- **[`sql/01_setup_and_load.sql`](sql/01_setup_and_load.sql)** — database creation and the raw CSV load
- **[`sql/02_data_cleaning.sql`](sql/02_data_cleaning.sql)** — every transformation: price, discount, MRP, rating, brand name, and final row-level quality checks
- **[`sql/03_eda_univariate.sql`](sql/03_eda_univariate.sql)** — nulls, spread, percentiles, outliers, distributions
- **[`sql/04_eda_bivariate.sql`](sql/04_eda_bivariate.sql)** — rating vs. reviews, brand vs. category, brand vs. price
- **[`sql/05_eda_multivariate.sql`](sql/05_eda_multivariate.sql)** — price/MRP covariance by sub-category

---

## 🛠️ Concepts & Techniques

| Concept | Role | Why It's Here |
|---|---|---|
| `REGEXP_SUBSTR` / `REGEXP_REPLACE` | Pull numbers out of free text | Ratings and discounts are unstructured strings, not clean fields |
| `PERCENT_RANK()` window function | Compute percentiles | MySQL has no `PERCENTILE_CONT`; this is the workaround |
| Stored Procedure | Reusable percentile lookup | Any percentile can be queried on demand instead of hardcoding one query per cutoff |
| `SUBSTRING_INDEX` | Extract brand from title | No dedicated brand column exists in the source data |
| `CASE` statements | Categorize discount types, price buckets | Collapse dozens of free-text variants into a handful of categories |
| Manual covariance / correlation / slope | Bivariate & multivariate analysis | MySQL has no built-in `CORR()`; these are hand-written `SUM`/`AVG` expressions |

---

## 🗂️ Project Structure

```
ElectroSQL/
├── dataset/
│   └── ElectronicsData.csv
├── sql/
│   ├── 01_setup_and_load.sql
│   ├── 02_data_cleaning.sql
│   ├── 03_eda_univariate.sql
│   ├── 04_eda_bivariate.sql
│   └── 05_eda_multivariate.sql
└── README.md
```

---

## 🚀 Running the Analysis

### Prerequisites
- MySQL Server (Workbench or CLI, either works)

### Steps

```bash
# 1. Set up the database and load the raw data
mysql -u root -p < sql/01_setup_and_load.sql

# 2. Clean and transform the data
mysql -u root -p < sql/02_data_cleaning.sql

# 3. Run the analysis, in order
mysql -u root -p < sql/03_eda_univariate.sql
mysql -u root -p < sql/04_eda_bivariate.sql
mysql -u root -p < sql/05_eda_multivariate.sql
```

> `01_setup_and_load.sql` loads from a hardcoded local file path (`LOAD DATA INFILE`) — update that path to wherever `ElectronicsData.csv` sits on your machine before running it.

---

## 📝 Design Notes

- **Percentiles are a reusable stored procedure, not one-off queries.** `get_price_by_percentile()` takes any cutoff (0.25, 0.50, 0.90 — whatever's needed) and returns the price at that percentile, so adding a new percentile later doesn't mean writing a new query from scratch.
- **The MRP regex bug is documented, not silently fixed.** The point of this project was to show real EDA work, including the parts that don't go cleanly — a repo where every query works flawlessly on the first read is less honest than one that shows where the assumptions broke.
- **The script is split into 5 phase files, not one long script.** Setup, cleaning, and each level of analysis (univariate/bivariate/multivariate) can be reviewed, run, or re-run independently without scrolling through 200 lines to find the relevant part.

---

## 💭 Reflection

*[Draft — worth rewriting in your own words once you've sat with it a bit.]*

Doing the whole pipeline in SQL made the parts pandas usually hides feel a lot more real — writing out `REGEXP_REPLACE` by hand instead of calling `.str.replace()`, or building correlation from `SUM`/`AVG` instead of `.corr()`, meant actually seeing where the formulas can quietly break. The MRP bug was the clearest example of that: it wasn't a bug I went looking for, it just showed up because nothing was hidden behind a library call.

---

## About the Author

**Rushit Tholiya**
[LinkedIn Profile](https://www.linkedin.com/in/rushit-tholiya-605341311/)

[GitHub Profile](https://github.com/Rushit004)

<div align="center">

![footer](https://capsule-render.vercel.app/api?type=waving&color=0:396AFC,100:1B3B6F&height=120&section=footer)

</div>