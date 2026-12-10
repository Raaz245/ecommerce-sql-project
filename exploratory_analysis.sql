-- 01 exploratory analysis

-- row count of every table

SELECT 'olist_customers' AS table_name, COUNT(*) AS row_count FROM olist_customers
UNION ALL
SELECT 'olist_sellers', COUNT(*) FROM olist_sellers
UNION ALL
SELECT 'olist_products', COUNT(*) FROM olist_products
UNION ALL
SELECT 'olist_orders', COUNT(*) FROM olist_orders
UNION ALL
SELECT 'olist_order_items', COUNT(*) FROM olist_order_items
UNION ALL
SELECT 'olist_order_payments', COUNT(*) FROM olist_order_payments
UNION ALL
SELECT 'olist_order_reviews', COUNT(*) FROM olist_order_reviews
UNION ALL
SELECT 'olist_geolocation', COUNT(*) FROM olist_geolocation
UNION ALL
SELECT 'product_category_name_translation', COUNT(*) FROM product_category_name_translation
ORDER BY table_name;

-- orders by status
SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM olist_orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- revenue of delivered orders (avg is per order, not per item)
WITH order_totals AS (
    SELECT o.order_id, SUM(oi.price + oi.freight_value) AS order_value
    FROM olist_orders o
    JOIN olist_order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id
)
SELECT
    COUNT(*) AS total_orders,
    ROUND(SUM(order_value)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(order_value)::NUMERIC, 2) AS avg_order_value,
    ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY order_value))::NUMERIC, 2) AS median_order_value,
    ROUND(MIN(order_value)::NUMERIC, 2) AS min_order_value,
    ROUND(MAX(order_value)::NUMERIC, 2) AS max_order_value
FROM order_totals;

-- monthly orders and revenue, delivered only
SELECT
    EXTRACT(YEAR FROM o.order_purchase_timestamp) AS year,
    EXTRACT(MONTH FROM o.order_purchase_timestamp) AS month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.price + oi.freight_value)::NUMERIC, 2) AS monthly_revenue
FROM olist_orders o
JOIN olist_order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp IS NOT NULL
GROUP BY year, month
ORDER BY year, month;

-- payment types
SELECT
    payment_type,
    COUNT(*) AS total_transactions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage,
    ROUND(SUM(payment_value)::NUMERIC, 2) AS total_value,
    ROUND(AVG(payment_value)::NUMERIC, 2) AS avg_value
FROM olist_order_payments
GROUP BY payment_type
ORDER BY total_transactions DESC;

-- top 10 states by orders
SELECT
    c.customer_state,
    COUNT(*) AS total_orders,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM olist_customers c
JOIN olist_orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_state
ORDER BY total_orders DESC
LIMIT 10;

-- top 10 cities by orders
SELECT
    c.customer_city,
    c.customer_state,
    COUNT(*) AS total_orders
FROM olist_customers c
JOIN olist_orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_city, c.customer_state
ORDER BY total_orders DESC
LIMIT 10;

-- top 10 categories by revenue (price only)
SELECT
    COALESCE(t.product_category_name_english, p.product_category_name) AS category,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS total_revenue,
    ROUND(AVG(oi.price)::NUMERIC, 2) AS avg_price
FROM olist_order_items oi
JOIN olist_products p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY category
ORDER BY total_revenue DESC
LIMIT 10;

-- review scores
SELECT
    review_score,
    COUNT(*) AS total_reviews,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM olist_order_reviews
GROUP BY review_score
ORDER BY review_score DESC;

-- delivery time in days, purchase to customer
SELECT
    ROUND(AVG(d)::NUMERIC, 1) AS avg_delivery_days,
    ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY d))::NUMERIC, 1) AS median_delivery_days,
    ROUND(MIN(d)::NUMERIC, 1) AS min_delivery_days,
    ROUND(MAX(d)::NUMERIC, 1) AS max_delivery_days
FROM (
    SELECT EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400 AS d
    FROM olist_orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_purchase_timestamp IS NOT NULL
) ;