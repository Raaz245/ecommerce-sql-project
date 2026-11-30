/*
 * Query Tuning, Indexing & Execution Plan Notes (PostgreSQL)
 * Dataset: Brazilian E-Commerce (Olist)
 */

-- 1. Indexes for common joins, date filters, and status lookups
CREATE INDEX IF NOT EXISTS idx_orders_customer_id
    ON orders (customer_id);

CREATE INDEX IF NOT EXISTS idx_orders_purchase_timestamp
    ON orders (order_purchase_timestamp);

CREATE INDEX IF NOT EXISTS idx_orders_status
    ON orders (order_status);

CREATE INDEX IF NOT EXISTS idx_order_items_order_id
    ON order_items (order_id);

CREATE INDEX IF NOT EXISTS idx_order_items_seller_id
    ON order_items (seller_id);

CREATE INDEX IF NOT EXISTS idx_order_items_product_id
    ON order_items (product_id);

CREATE INDEX IF NOT EXISTS idx_payments_order_id
    ON payments (order_id);

CREATE INDEX IF NOT EXISTS idx_reviews_order_id
    ON reviews (order_id);

CREATE INDEX IF NOT EXISTS idx_orders_customer_purchase
    ON orders (customer_id, order_purchase_timestamp);

CREATE INDEX IF NOT EXISTS idx_order_items_seller_price
    ON order_items (seller_id, price);


-- 2. SARGable date filtering + pre-aggregation before joining customers
-- Wrapping order_purchase_timestamp in EXTRACT(YEAR FROM ...) prevents clean index range scans.
EXPLAIN (ANALYZE, BUFFERS)
WITH order_totals_2017 AS (
    SELECT
        o.customer_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        SUM(p.payment_value) AS total_spent
    FROM orders o
    JOIN payments p
        ON o.order_id = p.order_id
    WHERE o.order_purchase_timestamp >= TIMESTAMP '2017-01-01 00:00:00'
      AND o.order_purchase_timestamp < TIMESTAMP '2018-01-01 00:00:00'
    GROUP BY o.customer_id
    HAVING COUNT(DISTINCT o.order_id) > 1
)
SELECT
    c.customer_id,
    c.customer_unique_id,
    ot.order_count,
    ROUND(ot.total_spent::numeric, 2) AS total_spent
FROM customers c
JOIN order_totals_2017 ot
    ON c.customer_id = ot.customer_id
ORDER BY total_spent DESC;


-- 3. Monthly seller revenue, review rating, and month-over-month delta
-- Pre-aggregating reviews by order avoids multiplying order_items rows when an order has multiple reviews.
EXPLAIN (ANALYZE, BUFFERS)
WITH order_ratings AS (
    SELECT
        order_id,
        AVG(review_score::numeric) AS avg_order_rating,
        COUNT(review_score) AS review_rows
    FROM reviews
    GROUP BY order_id
),
seller_monthly AS (
    SELECT
        oi.seller_id,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month,
        COUNT(DISTINCT oi.order_id) AS orders_count,
        SUM(oi.price) AS monthly_revenue,
        SUM(orr.avg_order_rating * orr.review_rows) / NULLIF(SUM(orr.review_rows), 0) AS weighted_rating
    FROM order_items oi
    JOIN orders o
        ON oi.order_id = o.order_id
    LEFT JOIN order_ratings orr
        ON oi.order_id = orr.order_id
    WHERE o.order_purchase_timestamp >= TIMESTAMP '2017-01-01 00:00:00'
    GROUP BY oi.seller_id, DATE_TRUNC('month', o.order_purchase_timestamp)
)
SELECT
    seller_id,
    order_month,
    orders_count,
    ROUND(monthly_revenue::numeric, 2) AS monthly_revenue,
    ROUND(weighted_rating::numeric, 2) AS avg_rating,
    LAG(ROUND(monthly_revenue::numeric, 2)) OVER (
        PARTITION BY seller_id
        ORDER BY order_month
    ) AS prev_month_revenue
FROM seller_monthly
WHERE monthly_revenue > 1000
ORDER BY seller_id, order_month;


-- 4. Running total window frame
-- UNBOUNDED FOLLOWING includes future rows in the partition; use UNBOUNDED PRECEDING AND CURRENT ROW for a running total.
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    seller_id,
    order_id,
    price,
    ROUND(
        SUM(price) OVER (
            PARTITION BY seller_id
            ORDER BY order_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )::numeric,
        2
    ) AS running_seller_total
FROM order_items
LIMIT 10000;


-- 5. Keep required joins as INNER JOIN and only LEFT JOIN optional tables (like reviews)
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    o.order_id,
    c.customer_unique_id,
    oi.seller_id,
    p.payment_value,
    r.review_score
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN order_items oi
    ON o.order_id = oi.order_id
JOIN payments p
    ON o.order_id = p.order_id
LEFT JOIN reviews r
    ON o.order_id = r.order_id
LIMIT 5000;


-- 6. Filter row-level predicates in WHERE before aggregating
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    seller_id,
    COUNT(DISTINCT order_id) AS order_count,
    ROUND(SUM(price)::numeric, 2) AS revenue
FROM order_items
WHERE price > 50
GROUP BY seller_id
HAVING SUM(price) > 10000;


-- 7. Cohort retention by calendar months since first order
-- Uses true calendar month differences via age() rather than dividing day differences by 30.
-- Note: Olist assigns a new customer_id per order; swap to customer_unique_id if you have a customer lookup.
EXPLAIN (ANALYZE, BUFFERS)
WITH first_orders AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(order_purchase_timestamp))::date AS cohort_month
    FROM orders
    GROUP BY customer_id
),
cohort_activity AS (
    SELECT
        fo.cohort_month,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS purchase_month,
        (
            EXTRACT(YEAR FROM age(DATE_TRUNC('month', o.order_purchase_timestamp), fo.cohort_month)) * 12
            + EXTRACT(MONTH FROM age(DATE_TRUNC('month', o.order_purchase_timestamp), fo.cohort_month))
        )::int AS months_since_first,
        o.customer_id
    FROM first_orders fo
    JOIN orders o
        ON fo.customer_id = o.customer_id
    WHERE fo.cohort_month >= DATE '2016-09-01'
)
SELECT
    cohort_month,
    months_since_first,
    COUNT(DISTINCT customer_id) AS active_customers
FROM cohort_activity
WHERE months_since_first BETWEEN 0 AND 24
GROUP BY cohort_month, months_since_first
ORDER BY cohort_month, months_since_first;


-- 8. Seller composite scorecard (deduplicated to seller-order grain)
EXPLAIN (ANALYZE, BUFFERS)
WITH order_review_summary AS (
    SELECT
        order_id,
        AVG(review_score::numeric) AS avg_score,
        COUNT(review_score) AS review_cnt
    FROM reviews
    GROUP BY order_id
),
seller_order_level AS (
    SELECT
        oi.seller_id,
        o.order_id,
        SUM(oi.price) AS order_revenue,
        ors.avg_score,
        ors.review_cnt,
        CASE
            WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 1
            ELSE 0
        END AS is_on_time
    FROM order_items oi
    JOIN orders o
        ON oi.order_id = o.order_id
    LEFT JOIN order_review_summary ors
        ON o.order_id = ors.order_id
    WHERE o.order_delivered_customer_date IS NOT NULL
    GROUP BY
        oi.seller_id,
        o.order_id,
        ors.avg_score,
        ors.review_cnt,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date
),
seller_summary AS (
    SELECT
        seller_id,
        COUNT(*) AS total_orders,
        SUM(order_revenue) AS total_revenue,
        SUM(avg_score * review_cnt) / NULLIF(SUM(review_cnt), 0) AS avg_rating,
        SUM(review_cnt) AS review_count,
        AVG(is_on_time::numeric) * 100.0 AS on_time_delivery_pct
    FROM seller_order_level
    GROUP BY seller_id
    HAVING COUNT(*) >= 20
)
SELECT
    seller_id,
    total_orders,
    ROUND(total_revenue::numeric, 2) AS total_revenue,
    ROUND(avg_rating::numeric, 2) AS avg_rating,
    review_count,
    ROUND(on_time_delivery_pct::numeric, 2) AS on_time_delivery_pct,
    ROUND(
        (
            (COALESCE(avg_rating, 0) / 5.0 * 40.0)
            + (COALESCE(on_time_delivery_pct, 0) / 100.0 * 40.0)
            + (LEAST(COALESCE(review_count, 0)::numeric / 100.0, 1.0) * 20.0)
        )::numeric,
        2
    ) AS quality_score
FROM seller_summary
ORDER BY quality_score DESC
LIMIT 50;


-- 9. Slow query lookup (requires pg_stat_statements extension)
-- CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
SELECT
    query,
    calls,
    ROUND(total_exec_time::numeric, 2) AS total_exec_time_ms,
    ROUND(mean_exec_time::numeric, 2) AS mean_exec_time_ms,
    ROUND(max_exec_time::numeric, 2) AS max_exec_time_ms
FROM pg_stat_statements
WHERE query NOT ILIKE '%pg_stat_statements%'
ORDER BY mean_exec_time DESC
LIMIT 15;


-- 10. Materialized view for daily seller rollups
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_daily_seller_metrics AS
WITH order_ratings AS (
    SELECT
        order_id,
        AVG(review_score::numeric) AS avg_order_rating,
        COUNT(review_score) AS review_rows
    FROM reviews
    GROUP BY order_id
)
SELECT
    o.order_purchase_timestamp::date AS sale_date,
    oi.seller_id,
    COUNT(DISTINCT oi.order_id) AS daily_orders,
    ROUND(SUM(oi.price)::numeric, 2) AS daily_revenue,
    ROUND((SUM(orr.avg_order_rating * orr.review_rows) / NULLIF(SUM(orr.review_rows), 0))::numeric, 2) AS daily_avg_rating
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
LEFT JOIN order_ratings orr
    ON oi.order_id = orr.order_id
GROUP BY o.order_purchase_timestamp::date, oi.seller_id;

CREATE INDEX IF NOT EXISTS idx_mv_daily_seller_metrics_seller_date
    ON mv_daily_seller_metrics (seller_id, sale_date);

-- REFRESH MATERIALIZED VIEW CONCURRENTLY mv_daily_seller_metrics;


-- 11. Range partitioning example for large timestamped tables
-- In PostgreSQL, declarative RANGE partitioning on a timestamp column works directly with
-- timestamp range predicates (e.g., >= '2017-01-01' and < '2018-01-01') for partition pruning.
/*
CREATE TABLE orders_partitioned (
    order_id text NOT NULL,
    customer_id text NOT NULL,
    order_status text,
    order_purchase_timestamp timestamp NOT NULL
) PARTITION BY RANGE (order_purchase_timestamp);

CREATE TABLE orders_2016 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2016-01-01 00:00:00') TO ('2017-01-01 00:00:00');

CREATE TABLE orders_2017 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2017-01-01 00:00:00') TO ('2018-01-01 00:00:00');
*/
