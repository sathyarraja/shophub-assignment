USE shophub;

-- ============================================================
-- QUESTION 21: Customers who spent more than average in their state
-- ============================================================
WITH customer_spending AS (
    SELECT
        c.customer_id,
        c.customer_unique_id,
        c.customer_state,
        c.customer_city,
        ROUND(SUM(op.payment_value), 2) AS total_spent
    FROM customers c
    JOIN orders         o  ON c.customer_id = o.customer_id
    JOIN order_payments op ON o.order_id    = op.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_id, c.customer_unique_id, c.customer_state, c.customer_city
)
SELECT
    cs.customer_id,
    cs.customer_unique_id,
    cs.customer_state,
    cs.customer_city,
    cs.total_spent,
    (
        SELECT ROUND(AVG(cs2.total_spent), 2)
        FROM customer_spending cs2
        WHERE cs2.customer_state = cs.customer_state
    ) AS state_avg_spending,
    ROUND(cs.total_spent - (
        SELECT AVG(cs2.total_spent)
        FROM customer_spending cs2
        WHERE cs2.customer_state = cs.customer_state
    ), 2) AS above_avg_by
FROM customer_spending cs
WHERE cs.total_spent > (
    SELECT AVG(cs2.total_spent)
    FROM customer_spending cs2
    WHERE cs2.customer_state = cs.customer_state
)
ORDER BY cs.customer_state, cs.total_spent DESC;

-- ============================================================
-- QUESTION 22: 2nd highest revenue product in each category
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
        ) AS rev_rank
    FROM product_revenue
)
SELECT product_category_name, product_id, total_revenue, rev_rank
FROM ranked
WHERE rev_rank = 2
ORDER BY product_category_name;

-- ============================================================
-- QUESTION 23: Recursive CTE for product category hierarchy
-- ============================================================
CREATE TEMPORARY TABLE IF NOT EXISTS category_hierarchy (
    category_id   INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL,
    parent_id     INT,
    FOREIGN KEY (parent_id) REFERENCES category_hierarchy(category_id)
);

INSERT INTO category_hierarchy (category_name, parent_id) VALUES
('Electronics', NULL), ('Home & Living', NULL), ('Fashion', NULL),
('Phones', 1), ('Computers', 1), ('Furniture', 2), ('Kitchen', 2),
('Clothing', 3), ('Shoes', 3),
('Smartphones', 4), ('Laptops', 5), ('Sofas', 6), ('Coffee Makers', 7);

WITH RECURSIVE category_tree AS (
    SELECT
        category_id, category_name, parent_id, 0 AS depth,
        CAST(category_name AS CHAR(500)) AS full_path
    FROM category_hierarchy
    WHERE parent_id IS NULL

    UNION ALL

    SELECT
        ch.category_id, ch.category_name, ch.parent_id,
        ct.depth + 1,
        CONCAT(ct.full_path, ' > ', ch.category_name)
    FROM category_hierarchy ch
    JOIN category_tree ct ON ch.parent_id = ct.category_id
)
SELECT
    category_id,
    CONCAT(REPEAT('  ', depth), category_name) AS indented_name,
    depth,
    full_path
FROM category_tree
ORDER BY full_path;

-- ============================================================
-- QUESTION 24: Customers with 3+ consecutive months of purchases
-- ============================================================
WITH customer_months AS (
    SELECT DISTINCT
        c.customer_unique_id,
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS purchase_month
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
),
month_with_gaps AS (
    SELECT
        customer_unique_id,
        purchase_month,
        LAG(purchase_month) OVER (
            PARTITION BY customer_unique_id
            ORDER BY purchase_month
        ) AS prev_month
    FROM customer_months
),
consecutive_flags AS (
    SELECT
        customer_unique_id, purchase_month, prev_month,
        CASE
            WHEN prev_month IS NULL THEN 0
            WHEN PERIOD_DIFF(
                DATE_FORMAT(purchase_month, '%Y%m'),
                DATE_FORMAT(prev_month, '%Y%m')
            ) = 1 THEN 1
            ELSE 0
        END AS is_consecutive
    FROM month_with_gaps
),
streak_groups AS (
    SELECT
        customer_unique_id, purchase_month, is_consecutive,
        SUM(CASE WHEN is_consecutive = 0 THEN 1 ELSE 0 END)
            OVER (PARTITION BY customer_unique_id ORDER BY purchase_month) AS streak_group
    FROM consecutive_flags
),
streak_lengths AS (
    SELECT
        customer_unique_id, streak_group,
        COUNT(*)           AS consecutive_months,
        MIN(purchase_month) AS streak_start,
        MAX(purchase_month) AS streak_end
    FROM streak_groups
    GROUP BY customer_unique_id, streak_group
)
SELECT DISTINCT
    customer_unique_id,
    consecutive_months,
    streak_start,
    streak_end
FROM streak_lengths
WHERE consecutive_months >= 3
ORDER BY consecutive_months DESC;
