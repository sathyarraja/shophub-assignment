USE shophub;

-- ============================================================
-- QUESTION 25: 7-day moving average of daily order count
-- ============================================================
WITH daily_orders AS (
    SELECT
        DATE(order_purchase_timestamp) AS order_date,
        COUNT(*)                       AS daily_order_count
    FROM orders
    WHERE order_status NOT IN ('canceled', 'unavailable')
    GROUP BY DATE(order_purchase_timestamp)
)
SELECT
    order_date,
    daily_order_count,
    ROUND(AVG(daily_order_count) OVER (
        ORDER BY order_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg_7day,
    ROUND(AVG(daily_order_count) OVER (
        ORDER BY order_date
        ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg_30day
FROM daily_orders
ORDER BY order_date;

-- ============================================================
-- QUESTION 26: Gap in days between consecutive orders per customer
-- ============================================================
WITH customer_order_dates AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,
        LAG(o.order_purchase_timestamp) OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp
        ) AS prev_order_date
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
)
SELECT
    customer_unique_id,
    order_id,
    order_purchase_timestamp        AS current_order_date,
    prev_order_date,
    CASE
        WHEN prev_order_date IS NULL THEN NULL
        ELSE DATEDIFF(order_purchase_timestamp, prev_order_date)
    END                             AS days_since_last_order
FROM customer_order_dates
ORDER BY customer_unique_id, order_purchase_timestamp;

-- ============================================================
-- QUESTION 27: Top 3 sellers by revenue per state
-- ============================================================
WITH seller_state_revenue AS (
    SELECT
        s.seller_id,
        s.seller_state,
        s.seller_city,
        ROUND(SUM(oi.price), 2)     AS total_revenue,
        COUNT(DISTINCT oi.order_id) AS total_orders
    FROM sellers s
    JOIN order_items oi ON s.seller_id = oi.seller_id
    JOIN orders      o  ON oi.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY s.seller_id, s.seller_state, s.seller_city
),
ranked_sellers AS (
    SELECT
        seller_id, seller_state, seller_city,
        total_revenue, total_orders,
        RANK() OVER (
            PARTITION BY seller_state
            ORDER BY total_revenue DESC
        ) AS state_rank
    FROM seller_state_revenue
)
SELECT seller_state, state_rank, seller_id, seller_city, total_revenue, total_orders
FROM ranked_sellers
WHERE state_rank <= 3
ORDER BY seller_state, state_rank;

-- ============================================================
-- QUESTION 28: Running total of revenue with % of grand total
-- ============================================================
WITH daily_revenue AS (
    SELECT
        DATE(o.order_purchase_timestamp) AS order_date,
        ROUND(SUM(op.payment_value), 2)  AS daily_revenue
    FROM orders o
    JOIN order_payments op ON o.order_id = op.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY DATE(o.order_purchase_timestamp)
),
totals AS (
    SELECT SUM(daily_revenue) AS grand_total FROM daily_revenue
)
SELECT
    dr.order_date,
    dr.daily_revenue,
    ROUND(SUM(dr.daily_revenue) OVER (
        ORDER BY dr.order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ), 2)                                                    AS running_total,
    ROUND(SUM(dr.daily_revenue) OVER (
        ORDER BY dr.order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) / t.grand_total * 100, 4)                              AS cumulative_pct,
    ROUND(dr.daily_revenue / t.grand_total * 100, 4)         AS daily_pct
FROM daily_revenue dr, totals t
ORDER BY dr.order_date;
