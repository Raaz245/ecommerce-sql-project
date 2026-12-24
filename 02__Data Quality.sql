-- missing values analysis


SELECT
    'customers' AS table_name,
    COUNT(*) - COUNT(DISTINCT customer_id) AS duplicate_records
FROM customers

UNION ALL

SELECT
    'orders',
    COUNT(*) - COUNT(DISTINCT order_id)
FROM orders

UNION ALL

SELECT
    'order_items',
    COUNT(*) - COUNT(DISTINCT order_id || '-' || order_item_id)
FROM order_items

UNION ALL

SELECT
    'products',
    COUNT(*) - COUNT(DISTINCT product_id)
FROM products

UNION ALL

SELECT
    'sellers',
    COUNT(*) - COUNT(DISTINCT seller_id)
FROM sellers

UNION ALL

SELECT
    'payments',
    COUNT(*) - COUNT(DISTINCT order_id || '-' || payment_sequential)
FROM payments

UNION ALL

SELECT
    'reviews',
    COUNT(*) - COUNT(DISTINCT review_id)
FROM reviews;


--Primary Key Integrity

SELECT
    'customers' AS table_name,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_primary_keys
FROM customers

UNION ALL

SELECT
    'orders',
    COUNT(*) FILTER (WHERE order_id IS NULL)
FROM orders

UNION ALL

SELECT
    'order_items',
    COUNT(*) FILTER (
        WHERE order_id IS NULL OR order_item_id IS NULL
    )
FROM order_items

UNION ALL

SELECT
    'products',
    COUNT(*) FILTER (WHERE product_id IS NULL)
FROM products

UNION ALL

SELECT
    'sellers',
    COUNT(*) FILTER (WHERE seller_id IS NULL)
FROM sellers

UNION ALL

SELECT
    'payments',
    COUNT(*) FILTER (WHERE payment_value IS NULL OR payment_type IS NULL)
FROM payments

UNION ALL

SELECT
    'reviews',
    COUNT(*) FILTER (WHERE review_id IS NULL)
FROM reviews;


-- Check invalid numerical values

SELECT
    'Negative product prices' AS issue,
    COUNT(*) AS affected_records
FROM order_items
WHERE price < 0

UNION ALL

SELECT
    'Negative freight values',
    COUNT(*)
FROM order_items
WHERE freight_value < 0

UNION ALL

SELECT
    'Negative payment values',
    COUNT(*)
FROM payments
WHERE payment_value < 0

UNION ALL

SELECT
    'Invalid review scores',
    COUNT(*)
FROM reviews
WHERE review_score NOT BETWEEN 1 AND 5

UNION ALL

SELECT
    'Invalid payment installments',
    COUNT(*)
FROM payments
WHERE payment_installments < 1;


-- Check inconsistent order dates

SELECT
    COUNT(*) AS invalid_order_dates
FROM orders
WHERE
    order_delivered_customer_date < order_purchase_timestamp
    OR order_approved_at < order_purchase_timestamp
    OR order_delivered_carrier_date < order_purchase_timestamp;