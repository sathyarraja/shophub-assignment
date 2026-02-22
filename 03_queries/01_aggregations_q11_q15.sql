USE shophub;

-- ============================================================
-- QUESTION 11: Monthly revenue with MoM growth %
-- ============================================================
WITH monthly_revenue AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS revenue_month,
        ROUND(SUM(op.payment_value), 2)                  AS total_revenue
    FROM orders o
    JOIN order_payments op ON o.order_id = op.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
)
SELECT
    revenue_month,
    total_revenue,
    LAG(total_revenue) OVER (ORDER BY revenue_month) AS prev_month_revenue,
    CASE
        WHEN LAG(total_revenue) OVER (ORDER BY revenue_month) IS NULL THEN NULL
        WHEN LAG(total_revenue) OVER (ORDER BY revenue_month) = 0    THEN NULL
        ELSE ROUND(
            (total_revenue - LAG(total_revenue) OVER (ORDER BY revenue_month))
            / LAG(total_revenue) OVER (ORDER BY revenue_month) * 100, 2)
    END AS mom_growth_pct
FROM monthly_revenue
ORDER BY revenue_month;

-- ============================================================
-- QUESTION 12: Top 10 products by revenue in each category
-- ============================================================
WITH product_revenue AS (
    SELECT
        p.product_id,
        p.product_category_name,
        ROUND(SUM(oi.price), 2) AS total_revenue
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    WHERE p.product_category_name IS NOT NULL
    GROUP BY p.product_id, p.product_category_name
),
ranked AS (
    SELECT
        product_id,
        product_category_name,
        total_revenue,
        DENSE_RANK() OVER (
            PARTITION BY product_category_name
            ORDER BY total_revenue DESC
        ) AS revenue_rank
    FROM product_revenue
)
SELECT product_category_name, product_id, total_revenue, revenue_rank
FROM ranked
WHERE revenue_rank <= 10
ORDER BY product_category_name, revenue_rank;

-- ============================================================
-- QUESTION 13: Customer Lifetime Value with Bronze/Silver/Gold tier
-- ============================================================
WITH customer_clv AS (
    SELECT
        c.customer_id,
        c.customer_unique_id,
        c.customer_state,
        ROUND(SUM(op.payment_value), 2) AS clv,
        COUNT(DISTINCT o.order_id)      AS total_orders
    FROM customers c
    JOIN orders         o  ON c.customer_id = o.customer_id
    JOIN order_payments op ON o.order_id    = op.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_id, c.customer_unique_id, c.customer_state
)
SELECT
    customer_id,
    customer_unique_id,
    customer_state,
    clv,
    total_orders,
    CASE
        WHEN clv >= 1000 THEN 'Gold'
        WHEN clv >= 300  THEN 'Silver'
        ELSE                  'Bronze'
    END AS customer_tier
FROM customer_clv
ORDER BY clv DESC;

-- ============================================================
-- QUESTION 14: Sales report with ROLLUP
-- ============================================================
SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS year_month,
    WEEK(o.order_purchase_timestamp, 3)              AS week_number,
    DATE(o.order_purchase_timestamp)                 AS order_date,
    ROUND(SUM(op.payment_value), 2)                  AS revenue,
    COUNT(DISTINCT o.order_id)                       AS order_count
FROM orders o
JOIN order_payments op ON o.order_id = op.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m'),
    WEEK(o.order_purchase_timestamp, 3),
    DATE(o.order_purchase_timestamp)
WITH ROLLUP
ORDER BY year_month, week_number, order_date;

-- ============================================================
-- QUESTION 15: Seasonal patterns - best categories per month
-- ============================================================
WITH category_monthly AS (
    SELECT
        p.product_category_name,
        MONTH(o.order_purchase_timestamp)     AS month_num,
        MONTHNAME(o.order_purchase_timestamp) AS month_name,
        ROUND(SUM(oi.price), 2)               AS monthly_revenue,
        COUNT(DISTINCT o.order_id)            AS order_count
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    JOIN orders   o ON oi.order_id   = o.order_id
    WHERE p.product_category_name IS NOT NULL
      AND o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY p.product_category_name,
             MONTH(o.order_purchase_timestamp),
             MONTHNAME(o.order_purchase_timestamp)
),
ranked_by_month AS (
    SELECT
        month_num, month_name, product_category_name,
        monthly_revenue, order_count,
        RANK() OVER (PARTITION BY month_num ORDER BY monthly_revenue DESC) AS category_rank
    FROM category_monthly
)
SELECT month_num, month_name, product_category_name AS top_category,
       monthly_revenue, order_count, category_rank
FROM ranked_by_month
WHERE category_rank <= 5
ORDER BY month_num, category_rank;
