//*
 * Advanced Product Analytics
 * Dataset: Brazilian E-Commerce (Olist)
 */

-- 1. Cohort retention by first purchase month
-- Note: Swap customer_id for customer_unique_id if you have a customer-to-order mapping table.
WITH customer_cohorts AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(order_purchase_timestamp))::date AS cohort_month
    FROM orders
    GROUP BY customer_id
),
monthly_activity AS (
    SELECT
        cc.cohort_month,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS activity_month,
        (
            EXTRACT(YEAR FROM age(DATE_TRUNC('month', o.order_purchase_timestamp), cc.cohort_month)) * 12
            + EXTRACT(MONTH FROM age(DATE_TRUNC('month', o.order_purchase_timestamp), cc.cohort_month))
        )::int AS months_since_first,
        COUNT(DISTINCT o.customer_id) AS active_customers
    FROM customer_cohorts cc
    JOIN orders o
        ON cc.customer_id = o.customer_id
    GROUP BY
        cc.cohort_month,
        DATE_TRUNC('month', o.order_purchase_timestamp),
        months_since_first
),
cohort_sizes AS (
    SELECT
        cohort_month,
        active_customers AS cohort_size
    FROM monthly_activity
    WHERE months_since_first = 0
)
SELECT
    ma.cohort_month,
    ma.months_since_first,
    ma.active_customers,
    ROUND(
        (ma.active_customers::numeric / NULLIF(cs.cohort_size, 0)) * 100.0,
        2
    ) AS retention_pct
FROM monthly_activity ma
JOIN cohort_sizes cs
    ON ma.cohort_month = cs.cohort_month
ORDER BY ma.cohort_month, ma.months_since_first;
