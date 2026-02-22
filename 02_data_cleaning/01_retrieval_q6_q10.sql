USE shophub;

-- ============================================================
-- QUESTION 6: Transactions with COMMIT and ROLLBACK
-- ============================================================

-- Scenario A: Successful insert with COMMIT
START TRANSACTION;

INSERT INTO customers (customer_id, customer_unique_id, customer_zip_code, customer_city, customer_state)
VALUES ('CUST_CLEAN_001', 'UNIQUE_001', '01310-100', 'Sao Paulo', 'SP');

INSERT INTO orders (order_id, customer_id, order_status, order_purchase_timestamp, order_estimated_delivery_date)
VALUES ('ORD_CLEAN_001', 'CUST_CLEAN_001', 'delivered', '2023-01-15 10:00:00', '2023-01-30 00:00:00');

COMMIT;
SELECT 'Transaction A committed successfully' AS result;

-- Scenario B: ROLLBACK on error
START TRANSACTION;

INSERT INTO customers (customer_id, customer_unique_id, customer_zip_code, customer_city, customer_state)
VALUES ('CUST_CLEAN_002', 'UNIQUE_002', '20040-020', 'Rio de Janeiro', 'RJ');

-- This would fail with invalid status - demonstrating rollback
-- INSERT INTO orders (...) VALUES (..., 'INVALID_STATUS', ...);

ROLLBACK;
SELECT 'Transaction B rolled back - no data saved' AS result;

-- Scenario C: SAVEPOINT for partial rollback
START TRANSACTION;

INSERT INTO sellers (seller_id, seller_zip_code, seller_city, seller_state)
VALUES ('SELLER_CLEAN_001', '04101-300', 'Sao Paulo', 'SP');

SAVEPOINT after_seller_insert;

INSERT INTO products (product_id, product_category_name, product_weight_g)
VALUES ('PROD_CLEAN_001', 'electronics', 500);

COMMIT;
SELECT 'Transaction C with SAVEPOINT committed' AS result;

-- ============================================================
-- QUESTION 7: Customers sharing unique_id but different addresses
-- ============================================================
SELECT
    c1.customer_id        AS customer_id_1,
    c2.customer_id        AS customer_id_2,
    c1.customer_unique_id AS shared_unique_id,
    c1.customer_city      AS city_1,
    c2.customer_city      AS city_2,
    c1.customer_state     AS state_1,
    c2.customer_state     AS state_2
FROM customers c1
JOIN customers c2
    ON  c1.customer_unique_id = c2.customer_unique_id
    AND c1.customer_id < c2.customer_id
    AND (c1.customer_city  != c2.customer_city
      OR c1.customer_state != c2.customer_state)
ORDER BY c1.customer_unique_id;

-- ============================================================
-- QUESTION 8: Orphan records
-- ============================================================
SELECT oi.order_id, oi.order_item_id, oi.product_id, 'Missing Order' AS issue_type
FROM order_items oi
LEFT JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT oi.order_id, oi.order_item_id, oi.product_id, 'Missing Product' AS issue_type
FROM order_items oi
LEFT JOIN products p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL

ORDER BY issue_type, order_id;

-- ============================================================
-- QUESTION 9: Customers who never placed an order
-- ============================================================

-- Method 1: LEFT JOIN
SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_state, c.customer_city;

-- Method 2: NOT EXISTS (faster on large datasets)
SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state
FROM customers c
WHERE NOT EXISTS (
    SELECT 1 FROM orders o
    WHERE o.customer_id = c.customer_id
);

-- Count by state
SELECT c.customer_state, COUNT(*) AS never_ordered
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL
GROUP BY c.customer_state
ORDER BY never_ordered DESC;

-- ============================================================
-- QUESTION 10: Potential fraud - payment mismatch
-- ============================================================
SELECT
    o.order_id,
    o.order_status,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS items_total,
    ROUND(SUM(op.payment_value), 2)             AS payment_total,
    ROUND(SUM(op.payment_value) - SUM(oi.price + oi.freight_value), 2) AS discrepancy,
    CASE
        WHEN SUM(op.payment_value) > SUM(oi.price + oi.freight_value) THEN 'OVERPAID'
        WHEN SUM(op.payment_value) < SUM(oi.price + oi.freight_value) THEN 'UNDERPAID'
    END AS fraud_flag
FROM orders o
JOIN order_items    oi ON o.order_id = oi.order_id
JOIN order_payments op ON o.order_id = op.order_id
GROUP BY o.order_id, o.order_status
HAVING ABS(SUM(op.payment_value) - SUM(oi.price + oi.freight_value)) > 0.50
ORDER BY ABS(SUM(op.payment_value) - SUM(oi.price + oi.freight_value)) DESC;
