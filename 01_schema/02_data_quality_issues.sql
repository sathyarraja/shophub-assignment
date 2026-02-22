USE shophub;

-- ISSUE 1: Duplicate customers
SELECT customer_unique_id, COUNT(*) AS duplicate_count,
       GROUP_CONCAT(customer_id) AS all_customer_ids
FROM customers
GROUP BY customer_unique_id
HAVING COUNT(*) > 1;

-- ISSUE 2: Missing delivery timestamps on delivered orders
SELECT COUNT(*) AS missing_delivery_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;

-- ISSUE 3: Missing approval timestamps on active orders
SELECT COUNT(*) AS missing_approval_date
FROM orders
WHERE order_status IN ('approved','invoiced','processing','shipped','delivered')
  AND order_approved_at IS NULL;

-- ISSUE 4: NULL product categories
SELECT COUNT(*) AS uncategorized_products
FROM products
WHERE product_category_name IS NULL OR TRIM(product_category_name) = '';

-- ISSUE 5: Orphan order_items (missing order or product)
SELECT oi.order_id, oi.product_id
FROM order_items oi
LEFT JOIN orders   o ON oi.order_id   = o.order_id
LEFT JOIN products p ON oi.product_id = p.product_id
WHERE o.order_id IS NULL OR p.product_id IS NULL;

-- ISSUE 6: Zero or negative prices
SELECT order_id, product_id, price, freight_value
FROM order_items
WHERE price <= 0 OR freight_value < 0;

-- ISSUE 7: Payment value mismatch vs order items total
SELECT
    o.order_id,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS calculated_total,
    ROUND(SUM(op.payment_value), 2)             AS paid_total,
    ROUND(ABS(SUM(op.payment_value) - SUM(oi.price + oi.freight_value)), 2) AS discrepancy
FROM orders o
JOIN order_items    oi ON o.order_id = oi.order_id
JOIN order_payments op ON o.order_id = op.order_id
GROUP BY o.order_id
HAVING discrepancy > 0.01;

-- ISSUE 8: Impossible date sequences (delivered before purchased)
SELECT order_id, order_purchase_timestamp, order_delivered_customer_date
FROM orders
WHERE order_delivered_customer_date < order_purchase_timestamp;

-- ISSUE 9: Invalid review scores (outside 1-5)
SELECT review_id, order_id, review_score
FROM order_reviews
WHERE review_score NOT BETWEEN 1 AND 5;

-- ISSUE 10: Geolocation ZIP codes with extreme coordinate spread
SELECT geolocation_zip_code,
    COUNT(*) AS entry_count,
    MAX(geolocation_lat) - MIN(geolocation_lat) AS lat_spread
FROM geolocation
GROUP BY geolocation_zip_code
HAVING lat_spread > 1
ORDER BY lat_spread DESC;

-- SUMMARY: All issues at a glance
SELECT 'Duplicate customers'           AS issue, COUNT(*) AS count FROM (
    SELECT customer_unique_id FROM customers GROUP BY customer_unique_id HAVING COUNT(*) > 1) t
UNION ALL
SELECT 'Missing delivery date',        COUNT(*) FROM orders
    WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL
UNION ALL
SELECT 'Missing approval date',        COUNT(*) FROM orders
    WHERE order_status IN ('approved','invoiced','processing','shipped','delivered')
    AND order_approved_at IS NULL
UNION ALL
SELECT 'Uncategorized products',       COUNT(*) FROM products
    WHERE product_category_name IS NULL
UNION ALL
SELECT 'Zero/negative prices',         COUNT(*) FROM order_items WHERE price <= 0
UNION ALL
SELECT 'Invalid review scores',        COUNT(*) FROM order_reviews
    WHERE review_score NOT BETWEEN 1 AND 5
UNION ALL
SELECT 'Impossible delivery dates',    COUNT(*) FROM orders
    WHERE order_delivered_customer_date < order_purchase_timestamp;
