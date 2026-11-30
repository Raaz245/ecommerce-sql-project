/*
 * Customer Segmentation, Retention, and Geographic Analysis
 * Dataset: Brazilian E-Commerce (Olist)
 */

-- 1. Total unique customers
-- Note: Olist generates a new customer_id per order; customer_unique_id tracks individuals.
SELECT 
    COUNT(DISTINCT customer_unique_id) AS total_unique_customers
FROM customers;


-- 2. Top 10 cities by order volume
SELECT 
    c.customer_city,
    COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o 
    ON c.customer_id = o.customer_id
GROUP BY c.customer_city
ORDER BY total_orders DESC
LIMIT 10;


-- 3. Retention breakdown: One-time vs. repeat buyers
WITH customer_orders AS (
    SELECT 
        c.customer_unique_id,
        COUNT(o.order_id) AS order_count
    FROM customers c
    JOIN orders o 
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT 
    CASE 
        WHEN order_count = 1 THEN 'One-Time Buyer'
        ELSE 'Repeat Buyer'
    END AS customer_type,
    COUNT(*) AS total_customers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_total
FROM customer_orders
GROUP BY 1;


-- 4. Churned customers (inactive for 90+ days relative to the latest order in the dataset)
WITH customer_last_order AS (
    SELECT 
        c.customer_unique_id,
        MAX(o.order_purchase_timestamp) AS last_order_date
    FROM customers c
    JOIN orders o 
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT 
    COUNT(*) AS churned_customers
FROM customer_last_order
WHERE last_order_date < (
    SELECT MAX(order_purchase_timestamp) - INTERVAL '90 days' 
    FROM orders
);


-- 5. Top 10 customers by lifetime value (LTV)
SELECT 
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value)::numeric, 2) AS total_spent
FROM customers c
JOIN orders o 
    ON c.customer_id = o.customer_id
JOIN payments p 
    ON o.order_id = p.order_id
GROUP BY c.customer_unique_id
ORDER BY total_spent DESC
LIMIT 10;


-- 6. Customer distribution by state
SELECT 
    customer_state,
    COUNT(DISTINCT customer_unique_id) AS total_customers,
    ROUND(
        COUNT(DISTINCT customer_unique_id) * 100.0 / SUM(COUNT(DISTINCT customer_unique_id)) OVER (), 
        2
    ) AS pct_of_total
FROM customers
GROUP BY customer_state
ORDER BY total_customers DESC;
