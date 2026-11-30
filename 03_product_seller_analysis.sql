/*
 * Product & Seller Performance Analysis
 * Dataset: Brazilian E-Commerce (Olist)
 */

-- Top 10 product categories by item volume
SELECT
    pr.product_category,
    COUNT(*) AS total_units_sold,
    RANK() OVER (ORDER BY COUNT(*) DESC) AS sales_rank
FROM order_items oi
JOIN products pr
    ON oi.product_id = pr.product_id
GROUP BY pr.product_category
ORDER BY total_units_sold DESC
LIMIT 10;


-- Highest-rated product categories (minimum 100 reviews to filter out noise)
SELECT
    pr.product_category,
    ROUND(AVG(r.review_score)::numeric, 2) AS avg_rating,
    COUNT(r.review_id) AS total_reviews
FROM order_items oi
JOIN products pr
    ON oi.product_id = pr.product_id
JOIN reviews r
    ON oi.order_id = r.order_id
GROUP BY pr.product_category
HAVING COUNT(r.review_id) > 100
ORDER BY avg_rating DESC
LIMIT 10;


-- Lowest-rated product categories (minimum 100 reviews)
SELECT
    pr.product_category,
    ROUND(AVG(r.review_score)::numeric, 2) AS avg_rating,
    COUNT(r.review_id) AS total_reviews
FROM order_items oi
JOIN products pr
    ON oi.product_id = pr.product_id
JOIN reviews r
    ON oi.order_id = r.order_id
GROUP BY pr.product_category
HAVING COUNT(r.review_id) > 100
ORDER BY avg_rating ASC
LIMIT 5;


-- Category payment volume vs. average review score (pre-aggregated by order to avoid join fan-out)
WITH order_payments AS (
    SELECT
        order_id,
        SUM(payment_value) AS order_payment_value
    FROM payments
    GROUP BY order_id
),
order_ratings AS (
    SELECT
        order_id,
        AVG(review_score::numeric) AS avg_order_rating
    FROM reviews
    GROUP BY order_id
)
SELECT
    pr.product_category,
    ROUND(SUM(op.order_payment_value)::numeric, 2) AS total_payment_value,
    ROUND(AVG(orr.avg_order_rating), 2) AS avg_rating,
    COUNT(DISTINCT oi.order_id) AS total_orders
FROM order_items oi
JOIN products pr
    ON oi.product_id = pr.product_id
LEFT JOIN order_payments op
    ON oi.order_id = op.order_id
LEFT JOIN order_ratings orr
    ON oi.order_id = orr.order_id
GROUP BY pr.product_category
ORDER BY total_payment_value DESC NULLS LAST
LIMIT 15;


-- Top 10 sellers by gross item revenue (excludes freight)
SELECT
    oi.seller_id,
    ROUND(SUM(oi.price)::numeric, 2) AS total_revenue,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    DENSE_RANK() OVER (ORDER BY SUM(oi.price) DESC) AS revenue_rank
FROM order_items oi
GROUP BY oi.seller_id
ORDER BY total_revenue DESC
LIMIT 10;


-- Fastest sellers by average delivery time (minimum 10 delivered orders)
SELECT
    oi.seller_id,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400.0)::numeric,
        1
    ) AS avg_delivery_days,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_delivered_customer_date IS NOT NULL
GROUP BY oi.seller_id
HAVING COUNT(DISTINCT o.order_id) > 10
ORDER BY avg_delivery_days ASC
LIMIT 10;


-- Top 10 sellers by count of late deliveries
SELECT
    oi.seller_id,
    COUNT(DISTINCT o.order_id) AS late_deliveries,
    RANK() OVER (ORDER BY COUNT(DISTINCT o.order_id) DESC) AS late_rank
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_delivered_customer_date > o.order_estimated_delivery_date
GROUP BY oi.seller_id
ORDER BY late_deliveries DESC
LIMIT 10;


-- Seller scorecard for top sellers by item revenue (minimum 20 orders)
WITH order_review_avg AS (
    SELECT
        order_id,
        AVG(review_score::numeric) AS avg_rating
    FROM reviews
    GROUP BY order_id
),
seller_order_perf AS (
    SELECT
        oi.seller_id,
        o.order_id,
        SUM(oi.price) AS order_item_revenue,
        ora.avg_rating,
        CASE
            WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 1
            ELSE 0
        END AS is_on_time
    FROM order_items oi
    JOIN orders o
        ON oi.order_id = o.order_id
    LEFT JOIN order_review_avg ora
        ON o.order_id = ora.order_id
    WHERE o.order_delivered_customer_date IS NOT NULL
    GROUP BY oi.seller_id, o.order_id, ora.avg_rating, o.order_delivered_customer_date, o.order_estimated_delivery_date
)
SELECT
    seller_id,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(order_item_revenue)::numeric, 2) AS total_revenue,
    ROUND(AVG(avg_rating), 2) AS avg_rating,
    ROUND(AVG(is_on_time) * 100.0, 2) AS on_time_delivery_pct
FROM seller_order_perf
GROUP BY seller_id
HAVING COUNT(DISTINCT order_id) > 20
ORDER BY total_revenue DESC
LIMIT 15;
