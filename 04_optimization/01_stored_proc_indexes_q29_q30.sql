USE shophub;

-- ============================================================
-- QUESTION 29: Stored Procedure - Dynamic Discount Calculator
-- ============================================================

DELIMITER $$

DROP PROCEDURE IF EXISTS calculate_discount $$

CREATE PROCEDURE calculate_discount(
    IN  p_order_id      VARCHAR(50),
    OUT p_discount_pct  DECIMAL(5, 2),
    OUT p_discount_type VARCHAR(50),
    OUT p_final_price   DECIMAL(10, 2)
)
BEGIN
    DECLARE v_customer_id     VARCHAR(50);
    DECLARE v_order_value     DECIMAL(10, 2) DEFAULT 0;
    DECLARE v_previous_orders INT            DEFAULT 0;
    DECLARE v_is_first_order  BOOLEAN        DEFAULT FALSE;

    -- Step 1: Get customer for this order
    SELECT customer_id INTO v_customer_id
    FROM orders WHERE order_id = p_order_id LIMIT 1;

    -- Guard: order not found
    IF v_customer_id IS NULL THEN
        SET p_discount_pct  = 0;
        SET p_discount_type = 'ORDER_NOT_FOUND';
        SET p_final_price   = 0;
    ELSE

        -- Step 2: Get total value of this order
        SELECT COALESCE(SUM(payment_value), 0)
        INTO v_order_value
        FROM order_payments
        WHERE order_id = p_order_id;

        -- Step 3: Count previous orders for this customer
        SELECT COUNT(DISTINCT o2.order_id)
        INTO v_previous_orders
        FROM orders o1
        JOIN orders o2
            ON  o2.customer_id = o1.customer_id
            AND o2.order_id   != p_order_id
            AND o2.order_purchase_timestamp < o1.order_purchase_timestamp
            AND o2.order_status NOT IN ('canceled', 'unavailable')
        WHERE o1.order_id = p_order_id;

        -- Step 4: Check if first order
        IF v_previous_orders = 0 THEN
            SET v_is_first_order = TRUE;
        END IF;

        -- Step 5: Apply discount rules (only ONE applies)
        IF v_is_first_order THEN
            SET p_discount_pct  = 15.00;
            SET p_discount_type = 'NEW_CUSTOMER_15PCT';

        ELSEIF v_order_value > 500 THEN
            SET p_discount_pct  = 10.00;
            SET p_discount_type = 'HIGH_VALUE_ORDER_10PCT';

        ELSEIF v_previous_orders >= 5 THEN
            SET p_discount_pct  = 5.00;
            SET p_discount_type = 'LOYAL_CUSTOMER_5PCT';

        ELSE
            SET p_discount_pct  = 0;
            SET p_discount_type = 'NO_DISCOUNT';
        END IF;

        -- Step 6: Calculate final price
        SET p_final_price = ROUND(v_order_value * (1 - p_discount_pct / 100), 2);

    END IF;
END$$

DELIMITER ;

-- ============================================================
-- HOW TO USE: Replace with a real order_id from your data
-- ============================================================
-- CALL calculate_discount('your_order_id_here', @disc_pct, @disc_type, @final_price);
-- SELECT @disc_pct AS discount_pct, @disc_type AS reason, @final_price AS final_price;

-- ============================================================
-- QUESTION 30: Query Optimization with EXPLAIN ANALYZE
-- ============================================================

-- SLOW QUERY 1: Customer lookup by city/state
-- BEFORE (full table scan):
EXPLAIN ANALYZE
SELECT customer_id, customer_city, customer_state
FROM customers
WHERE customer_state = 'SP' AND customer_city = 'sao paulo';

-- Add index:
CREATE INDEX idx_customers_state_city ON customers(customer_state, customer_city);

-- AFTER (index range scan):
EXPLAIN ANALYZE
SELECT customer_id, customer_city, customer_state
FROM customers
WHERE customer_state = 'SP' AND customer_city = 'sao paulo';

-- ---------------------------------------------------------------

-- SLOW QUERY 2: Monthly revenue by status
-- BEFORE:
EXPLAIN ANALYZE
SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS month,
       COUNT(*) AS order_count
FROM orders
WHERE order_status = 'delivered'
GROUP BY month ORDER BY month;

-- Add index:
CREATE INDEX idx_orders_status_date ON orders(order_status, order_purchase_timestamp);

-- AFTER:
EXPLAIN ANALYZE
SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS month,
       COUNT(*) AS order_count
FROM orders
WHERE order_status = 'delivered'
GROUP BY month ORDER BY month;

-- ---------------------------------------------------------------

-- SLOW QUERY 3: Revenue by seller
-- BEFORE:
EXPLAIN ANALYZE
SELECT oi.seller_id, ROUND(SUM(oi.price), 2) AS revenue
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY oi.seller_id ORDER BY revenue DESC;

-- Add covering index:
CREATE INDEX idx_items_order_seller_price ON order_items(order_id, seller_id, price);

-- AFTER:
EXPLAIN ANALYZE
SELECT oi.seller_id, ROUND(SUM(oi.price), 2) AS revenue
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY oi.seller_id ORDER BY revenue DESC;

-- ---------------------------------------------------------------
-- View all indexes created:
SELECT TABLE_NAME, INDEX_NAME, COLUMN_NAME, INDEX_TYPE
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'shophub'
ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX;
