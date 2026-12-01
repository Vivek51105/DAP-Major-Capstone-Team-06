-- =====================================================================
-- 01_database_quality_filtering.sql  (combined file)
-- Contains: Part 1 Create Database | Part 2 Data Quality Checks | Part 3 Filtering & Sorting
-- Project : E-commerce Customer Behaviour & Marketing Analysis (2020-2026)
-- HOW TO RUN:
--   1. Run Part 1 (creates the empty tables).
--   2. Load the 4 CSV files into the tables (python build_database.py <csv_folder>, or
--      sqlite3 CLI: .mode csv  then  .import --skip 1 <file>.csv <table>).
--   3. Run Part 2 and Part 3 (they only read data).
-- NOTE: do not re-run Part 1 after loading data, because it drops and recreates the tables.
-- =====================================================================


-- #####################################################################
-- PART 1: CREATE DATABASE (schema, keys, indexes)
-- #####################################################################

-- =====================================================================
-- 01_create_database.sql
-- E-commerce Customer Behaviour & Marketing Analysis (2020-2026)
-- Purpose : create the SQLite database schema and indexes.
-- Data load: run  python build_database.py  (loads the four CSV files).
--            (Equivalent CLI: sqlite3 ecommerce.db  then  .mode csv / .import --skip 1 file table)
-- Tables  : customers (8,000) | orders (25,000) | monthly_revenue (75) | product_summary (140)
-- =====================================================================

DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS monthly_revenue;
DROP TABLE IF EXISTS product_summary;

CREATE TABLE customers (
    customer_id               TEXT PRIMARY KEY,
    country                   TEXT,
    age                       INTEGER,
    gender                    TEXT,
    membership_tier           TEXT,
    registration_date         TEXT,      -- ISO date YYYY-MM-DD
    total_orders              INTEGER,
    total_spend_usd           REAL,
    avg_order_value_usd       REAL,
    days_since_last_purchase  INTEGER,
    preferred_category        TEXT,
    preferred_device          TEXT,
    preferred_payment_method  TEXT,
    acquisition_channel       TEXT,
    reviews_given             INTEGER,
    avg_review_score          REAL,
    returns_made              INTEGER,
    wishlist_items            INTEGER,
    newsletter_subscribed     INTEGER,   -- 1 = yes, 0 = no
    churned                   INTEGER    -- 1 = churned, 0 = active
);

CREATE TABLE orders (
    order_id                     TEXT PRIMARY KEY,
    customer_id                  TEXT NOT NULL REFERENCES customers(customer_id),
    order_date                   TEXT,
    year                         INTEGER,
    month                        INTEGER,
    quarter                      TEXT,
    day_of_week                  TEXT,
    product_name                 TEXT,
    category                     TEXT,
    unit_price_usd               REAL,
    quantity                     INTEGER,
    subtotal_usd                 REAL,
    discount_pct                 REAL,
    discount_amount_usd          REAL,
    shipping_fee_usd             REAL,
    tax_pct                      REAL,
    tax_amount_usd               REAL,
    total_amount_usd             REAL,
    payment_method               TEXT,
    device_used                  TEXT,
    delivery_days                INTEGER,
    delivery_date                TEXT,
    order_status                 TEXT,   -- Delivered / Returned / Cancelled / Processing
    returned                     INTEGER,
    customer_rating              REAL,   -- optional; NULL when no rating given
    session_duration_minutes     REAL,
    pages_viewed_before_purchase INTEGER,
    is_repeat_customer           INTEGER
);

CREATE TABLE monthly_revenue (
    year             INTEGER,
    month            INTEGER,
    quarter          TEXT,
    orders           INTEGER,
    revenue_usd      REAL,
    avg_order_value  REAL,
    avg_discount_pct REAL,
    return_rate      REAL,
    unique_customers INTEGER,
    new_customers    INTEGER,
    PRIMARY KEY (year, month)
);

CREATE TABLE product_summary (
    category          TEXT,
    product_name      TEXT,
    total_orders      INTEGER,
    total_revenue_usd REAL,
    avg_price         REAL,
    avg_rating        REAL,
    return_rate       REAL,
    avg_discount_pct  REAL,
    avg_delivery_days REAL,
    PRIMARY KEY (category, product_name)
);

-- Indexes on join / filter columns
CREATE INDEX idx_orders_customer  ON orders(customer_id);
CREATE INDEX idx_orders_date      ON orders(order_date);
CREATE INDEX idx_orders_category  ON orders(category, product_name);
CREATE INDEX idx_customers_tier   ON customers(membership_tier);
CREATE INDEX idx_customers_channel ON customers(acquisition_channel);

-- #####################################################################
-- PART 2: DATA QUALITY CHECKS
-- #####################################################################

-- 02_data_quality_checks.sql : validate the imported data before analysis

-- Q1. Row counts per table
SELECT 'customers' AS tbl, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'monthly_revenue', COUNT(*) FROM monthly_revenue
UNION ALL SELECT 'product_summary', COUNT(*) FROM product_summary;

-- Q2. Orders whose customer is missing from customers (orphan keys)
SELECT COUNT(*) AS orphan_orders
FROM orders o LEFT JOIN customers c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL;

-- Q3. Customers with no order in the orders table
SELECT COUNT(*) AS customers_without_orders
FROM customers c LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

-- Q4. Missing values in key order columns
SELECT SUM(customer_rating IS NULL) AS missing_rating,
       ROUND(100.0 * SUM(customer_rating IS NULL) / COUNT(*), 1) AS missing_rating_pct,
       SUM(total_amount_usd IS NULL) AS missing_total
FROM orders;

-- Q5. Order status mix (counts and value)
SELECT order_status, COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 2) AS pct_orders,
       ROUND(SUM(total_amount_usd), 2) AS value_usd
FROM orders GROUP BY order_status ORDER BY orders DESC;

-- Q6. Reconciliation: customer snapshot vs order-level totals
WITH o AS (
  SELECT customer_id, COUNT(*) AS n_orders, SUM(total_amount_usd) AS spend
  FROM orders GROUP BY customer_id)
SELECT COUNT(*) AS customers_compared,
       SUM(c.total_orders <> COALESCE(o.n_orders,0)) AS order_count_mismatch,
       SUM(ABS(c.total_spend_usd - COALESCE(o.spend,0)) > 0.01) AS spend_mismatch,
       ROUND(SUM(c.total_orders),0) AS snapshot_orders,
       SUM(o.n_orders) AS orders_file_orders
FROM customers c LEFT JOIN o ON o.customer_id = c.customer_id;

-- Q7. Date coverage of the orders table
SELECT MIN(order_date) AS first_order, MAX(order_date) AS last_order,
       COUNT(DISTINCT year) AS years_covered FROM orders;

-- Q8. Does monthly_revenue equal DELIVERED orders aggregated by month? (difference should be ~0)
WITH d AS (SELECT year, month, COUNT(*) AS n, SUM(total_amount_usd) AS rev
           FROM orders WHERE order_status='Delivered' GROUP BY year, month)
SELECT COUNT(*) AS months_compared,
       SUM(d.n = m.orders) AS months_with_same_order_count,
       ROUND(MAX(ABS(d.rev - m.revenue_usd)),2) AS max_abs_revenue_diff
FROM monthly_revenue m JOIN d ON d.year = m.year AND d.month = m.month;

-- #####################################################################
-- PART 3: FILTERING AND SORTING
-- #####################################################################

-- 03_filtering_sorting.sql : WHERE, ORDER BY, LIMIT, CASE

-- Q1. Top 15 customers by lifetime spend (still active)
SELECT customer_id, country, membership_tier, acquisition_channel,
       total_orders, ROUND(total_spend_usd,2) AS total_spend_usd, days_since_last_purchase
FROM customers
WHERE churned = 0
ORDER BY total_spend_usd DESC
LIMIT 15;

-- Q2. High-value customers going quiet (not yet churned, no purchase 90+ days, spend > 2,000)
SELECT customer_id, country, membership_tier, acquisition_channel,
       ROUND(total_spend_usd,2) AS total_spend_usd, total_orders, days_since_last_purchase,
       newsletter_subscribed
FROM customers
WHERE churned = 0 AND days_since_last_purchase >= 90 AND total_spend_usd > 2000
ORDER BY total_spend_usd DESC
LIMIT 20;

-- Q3. Count of the at-risk high-value group above, and the revenue it represents
SELECT COUNT(*) AS at_risk_customers, ROUND(SUM(total_spend_usd),2) AS lifetime_spend_at_risk
FROM customers
WHERE churned = 0 AND days_since_last_purchase >= 90 AND total_spend_usd > 2000;

-- Q4. Churned customers who were high spenders (win-back candidates)
SELECT customer_id, membership_tier, acquisition_channel, preferred_category,
       ROUND(total_spend_usd,2) AS total_spend_usd, days_since_last_purchase, newsletter_subscribed
FROM customers
WHERE churned = 1 AND total_spend_usd > 3000
ORDER BY total_spend_usd DESC
LIMIT 15;

-- Q5. Largest delivered orders since 2025 bought with a discount of 20% or more
SELECT order_id, order_date, category, product_name, discount_pct, quantity,
       ROUND(total_amount_usd,2) AS total_amount_usd
FROM orders
WHERE order_status = 'Delivered' AND order_date >= '2025-01-01' AND discount_pct >= 20
ORDER BY total_amount_usd DESC
LIMIT 10;

-- Q6. Late deliveries (7+ days) that received a poor rating (<= 2.5)
SELECT order_id, category, delivery_days, customer_rating, order_status
FROM orders
WHERE delivery_days >= 7 AND customer_rating <= 2.5
ORDER BY delivery_days DESC, customer_rating ASC
LIMIT 15;

-- Q7. Customer age bands via CASE, filtered to 2025+ registrations
SELECT CASE WHEN age < 25 THEN '18-24' WHEN age < 35 THEN '25-34'
            WHEN age < 45 THEN '35-44' WHEN age < 55 THEN '45-54' ELSE '55+' END AS age_band,
       COUNT(*) AS customers, ROUND(AVG(total_spend_usd),2) AS avg_spend
FROM customers
WHERE registration_date >= '2025-01-01'
GROUP BY age_band ORDER BY age_band;
