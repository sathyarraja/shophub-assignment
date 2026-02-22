USE shophub;

-- ============================================================
-- QUESTION 16: Customer 360-degree view (5+ table join)
-- ============================================================
SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp) AS delivery_days,
    p.product_category_name,
    COUNT(oi.order_item_id)                AS items_in_order,
    ROUND(SUM(oi.price), 2)               AS items_subtotal,
    ROUND(SUM(oi.freight_value), 2)       AS freight_total,
    ROUND(SUM(op.payment_value), 2)       AS total_paid,
    GROUP_CONCAT(DISTINCT op.payment_type) AS payment_methods,
    r.review_score,
    r.review_comment_title
FROM customers c
JOIN orders         o  ON c.customer_id  = o.customer_id
JOIN order_items    oi ON o.order_id     = oi.order_id
JOIN products       p  ON oi.product_id  = p.product_id
JOIN order_payments op ON o.order_id     = op.order_id
LEFT JOIN order_reviews r ON o.order_id  = r.order_id
GROUP BY
    c.customer_id, c.customer_unique_id, c.customer_city, c.customer_state,
    o.order_id, o.order_status, o.order_purchase_timestamp,
    o.order_delivered_customer_date, p.product_category_name,
    r.review_score, r.review_comment_title
ORDER BY o.order_purchase_timestamp DESC
LIMIT 500;

-- ============================================================
-- QUESTION 17: Customers who bought electronics but NOT books
-- ============================================================
WITH electronics_buyers AS (
    SELECT DISTINCT c.customer_unique_id
    FROM customers c
    JOIN orders      o  ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id    = oi.order_id
    JOIN products    p  ON oi.product_id = p.product_id
    WHERE p.product_category_name IN (
        'eletronicos', 'informatica_acessorios',
        'telefonia', 'tablets_impressao_imagem'
    )
),
books_buyers AS (
    SELECT DISTINCT c.customer_unique_id
    FROM customers c
    JOIN orders      o  ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id    = oi.order_id
    JOIN products    p  ON oi.product_id = p.product_id
    WHERE p.product_category_name LIKE 'livros%'
)
SELECT c.customer_id, c.customer_unique_id, c.customer_city, c.customer_state
FROM customers c
WHERE c.customer_unique_id IN (SELECT customer_unique_id FROM electronics_buyers)
  AND c.customer_unique_id NOT IN (SELECT customer_unique_id FROM books_buyers)
ORDER BY c.customer_state, c.customer_city;

-- ============================================================
-- QUESTION 18: Sellers and their best-selling product per category
-- ============================================================
WITH seller_product_revenue AS (
    SELECT
        oi.seller_id,
        p.product_category_name,
        p.product_id,
        ROUND(SUM(oi.price), 2) AS product_revenue,
        COUNT(*)                AS units_sold
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    WHERE p.product_category_name IS NOT NULL
    GROUP BY oi.seller_id, p.product_category_name, p.product_id
),
ranked_products AS (
    SELECT
        seller_id, product_category_name, product_id,
        product_revenue, units_sold,
        ROW_NUMBER() OVER (
            PARTITION BY seller_id, product_category_name
            ORDER BY product_revenue DESC
        ) AS rn
    FROM seller_product_revenue
)
SELECT
    s.seller_id, s.seller_city, s.seller_state,
    r.product_category_name, r.product_id AS best_product_id,
    r.product_revenue, r.units_sold
FROM ranked_products r
JOIN sellers s ON r.seller_id = s.seller_id
WHERE r.rn = 1
ORDER BY s.seller_id, r.product_category_name;

-- ============================================================
-- QUESTION 19: Products frequently bought together
-- ============================================================
SELECT
    oi1.product_id        AS product_a,
    oi2.product_id        AS product_b,
    p1.product_category_name AS category_a,
    p2.product_category_name AS category_b,
    COUNT(*)              AS times_bought_together
FROM order_items oi1
JOIN order_items oi2
    ON  oi1.order_id   = oi2.order_id
    AND oi1.product_id < oi2.product_id
JOIN products p1 ON oi1.product_id = p1.product_id
JOIN products p2 ON oi2.product_id = p2.product_id
GROUP BY oi1.product_id, oi2.product_id,
         p1.product_category_name, p2.product_category_name
HAVING COUNT(*) >= 3
ORDER BY times_bought_together DESC
LIMIT 50;

-- ============================================================
-- QUESTION 20: Orders with shipping delays
-- ============================================================
SELECT
    o.order_id,
    o.order_purchase_timestamp,
    o.order_estimated_delivery_date,
    o.order_delivered_customer_date,
    DATEDIFF(o.order_delivered_customer_date,
             o.order_estimated_delivery_date) AS delay_days,
    c.customer_id,
    c.customer_city,
    c.customer_state,
    GROUP_CONCAT(DISTINCT s.seller_id)   AS seller_ids,
    GROUP_CONCAT(DISTINCT s.seller_city) AS seller_cities,
    GROUP_CONCAT(DISTINCT s.seller_state) AS seller_states
FROM orders o
JOIN customers   c  ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id    = oi.order_id
JOIN sellers     s  ON oi.seller_id  = s.seller_id
WHERE o.order_delivered_customer_date IS NOT NULL
  AND o.order_delivered_customer_date > o.order_estimated_delivery_date
GROUP BY
    o.order_id, o.order_purchase_timestamp,
    o.order_estimated_delivery_date, o.order_delivered_customer_date,
    c.customer_id, c.customer_city, c.customer_state
ORDER BY delay_days DESC;
