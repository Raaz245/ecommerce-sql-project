/*
 * Window Functions, Time Series & Ranking Queries
 * Dataset: Brazilian E-Commerce (Olist)
 */

-- 1. Month-over-month payment volume and % change
WITH monthly_payments AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month,
        ROUND(SUM(p.payment_value)::numeric, 2) AS monthly_revenue
    FROM orders o
    JOIN payments p
        ON o.order_id = p.order_id
    GROUP BY 1
)
SELECT
    order_month,
    monthly_revenue,
    LAG(monthly_revenue) OVER (ORDER BY order_month) AS prev_month_revenue,
    ROUND(
        (
            (monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY order_month))
            / NULLIF(LAG(monthly_revenue) OVER (ORDER BY order_month), 0)
            * 100
        )::numeric,
        2
    ) AS mom_growth_pct
FROM monthly_payments
ORDER BY order_month;


-- 2. Cumulative revenue over time
WITH monthly_payments AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month,
        ROUND(SUM(p.payment_value)::numeric, 2) AS monthly_revenue
    FROM orders o
    JOIN payments p
        ON o.order_id = p.order_id
    GROUP BY 1
)
SELECT
    order_month,
    monthly_revenue,
    ROUND(
        SUM(monthly_revenue) OVER (ORDER BY order_month ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)::numeric,
        2
    ) AS cumulative_revenue
FROM monthly_payments
ORDER BY order_month;


-- 3. Product category revenue ranking (order payments deduplicated to avoid multi-item inflation)
WITH order_payment_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS order_total
    FROM payments
    GROUP BY order_id
),
category_totals AS (
    SELECT
        pr.product_category,
        ROUND(SUM(opt.order_total)::numeric, 2) AS total_revenue,
        COUNT(DISTINCT oi.order_id) AS total_orders
    FROM order_items oi
    JOIN products pr
        ON oi.product_id = pr.product_id
    JOIN order_payment_totals opt
        ON oi.order_id = opt.order_id
    GROUP BY pr.product_category
)
SELECT
    product_category,
    total_revenue,
    total_orders,
    RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank
FROM category_totals
ORDER BY revenue_rank, product_category;


-- 4. Customer spending rank and percentile buckets
WITH customer_spending AS (
    SELECT
        c.customer_unique_id,
        ROUND(SUM(p.payment_value)::numeric, 2) AS total_spent
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    JOIN payments p
        ON o.order_id = p.order_id
    GROUP BY c.customer_unique_id
)
SELECT
    customer_unique_id,
    total_spent,
    DENSE_RANK() OVER (ORDER BY total_spent DESC) AS spending_rank,
    NTILE(100) OVER (ORDER BY total_spent DESC) AS spending_percentile
FROM customer_spending
ORDER BY total_spent DESC
LIMIT 20;


-- 5. Actual vs. estimated delivery performance
WITH delivery_windows AS (
    SELECT
        EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400.0 AS actual_days,
        EXTRACT(EPOCH FROM (order_estimated_delivery_date - order_purchase_timestamp)) / 86400.0 AS estimated_days
    FROM orders
    WHERE order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
),
classified_orders AS (
    SELECT
        CASE
            WHEN actual_days <= estimated_days - 5 THEN 'Delivered Very Early'
            WHEN actual_days <= estimated_days THEN 'On Time'
            WHEN actual_days <= estimated_days + 3 THEN 'Slightly Late'
            ELSE 'Significantly Late'
        END AS delivery_status
    FROM delivery_windows
)
SELECT
    delivery_status,
    COUNT(*) AS total_orders,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_orders
FROM classified_orders
GROUP BY delivery_status
ORDER BY total_orders DESC;


-- 6. Review score distribution and share
SELECT
    review_score,
    COUNT(*) AS total_reviews,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_reviews
FROM reviews
GROUP BY review_score
ORDER BY review_score DESC;


-- 7. Top seller per product category by gross item sales
WITH category_seller_sales AS (
    SELECT
        pr.product_category,
        oi.seller_id,
        ROUND(SUM(oi.price)::numeric, 2) AS seller_revenue,
        RANK() OVER (
            PARTITION BY pr.product_category
            ORDER BY SUM(oi.price) DESC
        ) AS category_rank
    FROM order_items oi
    JOIN products pr
        ON oi.product_id = pr.product_id
    GROUP BY pr.product_category, oi.seller_id
)
SELECT
    product_category,
    seller_id,
    seller_revenue
FROM category_seller_sales
WHERE category_rank = 1
ORDER BY seller_revenue DESC
LIMIT 15;
