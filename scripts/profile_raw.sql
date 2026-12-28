-- Lesson 04: Exploratory Data Profiling on All 8 Raw Olist Tables
-- Run each query inside Rosetta DBT Studio's SQL Editor (target: dev / DuckDB).

-- 1. Row counts across all 8 raw tables (~1.54M total rows)
SELECT 'olist_orders_dataset' AS table_name, COUNT(*) AS row_count FROM raw.olist_orders_dataset
UNION ALL SELECT 'olist_order_items_dataset', COUNT(*) FROM raw.olist_order_items_dataset
UNION ALL SELECT 'olist_order_payments_dataset', COUNT(*) FROM raw.olist_order_payments_dataset
UNION ALL SELECT 'olist_order_reviews_dataset', COUNT(*) FROM raw.olist_order_reviews_dataset
UNION ALL SELECT 'olist_customers_dataset', COUNT(*) FROM raw.olist_customers_dataset
UNION ALL SELECT 'olist_products_dataset', COUNT(*) FROM raw.olist_products_dataset
UNION ALL SELECT 'olist_sellers_dataset', COUNT(*) FROM raw.olist_sellers_dataset
UNION ALL SELECT 'olist_geolocation_dataset', COUNT(*) FROM raw.olist_geolocation_dataset
ORDER BY row_count DESC;

-- 2. Verify order purchase date window (August 2018 held back for Lesson 16 incremental!)
SELECT
    MIN(order_purchase_timestamp) AS first_order_at,
    MAX(order_purchase_timestamp) AS last_order_at,
    COUNT(*) AS loaded_orders
FROM raw.olist_orders_dataset;

-- 3. Classic real-world identity trap: customer_id (per order) vs customer_unique_id (real person)
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS distinct_order_customer_ids,
    COUNT(DISTINCT customer_unique_id) AS distinct_real_customers
FROM raw.olist_customers_dataset;

-- 4. Multi-row payment fan-out check (1 order can have multiple payment installments/vouchers)
SELECT
    COUNT(*) AS total_payment_rows,
    COUNT(DISTINCT order_id) AS distinct_orders,
    COUNT(*) - COUNT(DISTINCT order_id) AS extra_payment_rows
FROM raw.olist_order_payments_dataset;

-- 5. Top Portuguese product categories & missing category check
SELECT
    COALESCE(product_category_name, '(MISSING / NULL)') AS portuguese_category,
    COUNT(*) AS product_count
FROM raw.olist_products_dataset
GROUP BY 1
ORDER BY product_count DESC
LIMIT 10;
