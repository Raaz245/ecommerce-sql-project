/*
 * Exploratory KPIs & Baseline Trends
 * Dataset: Brazilian E-Commerce (Olist)
 * Note: Monetary values in Olist are in BRL (R$).
 */

-- Total payment value across all recorded transactions
SELECT 
    ROUND(SUM(payment_value)::numeric, 2) AS total_payment_value
FROM payments;


-- Total distinct orders
SELECT 
    COUNT(DISTINCT order_id) AS total_orders
FROM orders;


-- Average payment per transaction row
-- Note: An order split across multiple installments has multiple rows in payments.
SELECT 
    ROUND(AVG(payment_value)::numeric, 2) AS avg_payment_value
FROM payments;


-- Monthly payment volume over time
SELECT 
    DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month,
    ROUND(SUM(p.payment_value)::numeric, 2) AS monthly_payment_value
FROM orders o
JOIN payments p 
    ON o.order_id = p.order_id
GROUP BY 1
ORDER BY 1;


-- Top 5 product categories by total payment value
SELECT 
    pr.product_category,
    ROUND(SUM(p.payment_value)::numeric, 2) AS total_payment_value
FROM order_items oi
JOIN products pr 
    ON oi.product_id = pr.product_id
JOIN payments p 
    ON oi.order_id = p.order_id
GROUP BY pr.product_category
ORDER BY total_payment_value DESC
LIMIT 5;


-- Share of transactions by payment method
SELECT 
    payment_type,
    COUNT(*) AS total_transactions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_transactions
FROM payments
GROUP BY payment_type
ORDER BY total_transactions DESC;
