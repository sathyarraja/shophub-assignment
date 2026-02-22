USE shophub;

-- ============================================================
-- QUESTION 4: Remove duplicate customers
-- ============================================================

START TRANSACTION;

-- Step 1: Create temp table to identify which customer_id to keep
CREATE TEMPORARY TABLE temp_keep_customers AS
SELECT
    customer_unique_id,
    MAX(customer_id) AS keep_customer_id
FROM customers
GROUP BY customer_unique_id
HAVING COUNT(*) > 1;

-- Step 2: Reassign orders from duplicates to the kept record
UPDATE orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN temp_keep_customers t ON c.customer_unique_id = t.customer_unique_id
SET o.customer_id = t.keep_customer_id
WHERE o.customer_id != t.keep_customer_id;

-- Step 3: Delete duplicate customer rows
DELETE c
FROM customers c
JOIN temp_keep_customers t ON c.customer_unique_id = t.customer_unique_id
WHERE c.customer_id != t.keep_customer_id;

-- Step 4: Verify no more duplicates
SELECT customer_unique_id, COUNT(*) AS cnt
FROM customers
GROUP BY customer_unique_id
HAVING cnt > 1;

COMMIT;

DROP TEMPORARY TABLE temp_keep_customers;

-- ============================================================
-- QUESTION 5: Data Dictionary
-- ============================================================

/*
TABLE: customers
PURPOSE: Stores customer accounts. One real person can have multiple
         customer_ids, tracked via customer_unique_id.

COLUMN               TYPE          NULLABLE  DESCRIPTION
customer_id          VARCHAR(50)   NO        Surrogate PK; unique per order event
customer_unique_id   VARCHAR(50)   NO        True unique ID per real person
customer_zip_code    VARCHAR(10)   NO        Brazilian CEP postal code
customer_city        VARCHAR(100)  NO        City name
customer_state       CHAR(2)       NO        2-letter Brazilian state code

----------------------------------------------------------------------
TABLE: geolocation
PURPOSE: Maps Brazilian ZIP codes to geographic coordinates.

COLUMN                  TYPE           NULLABLE  DESCRIPTION
geolocation_zip_code    VARCHAR(10)    NO        Brazilian CEP
geolocation_lat         DECIMAL(10,6)  NO        Latitude (-90 to 90)
geolocation_lng         DECIMAL(10,6)  NO        Longitude (-180 to 180)
geolocation_city        VARCHAR(100)   NO        City name
geolocation_state       CHAR(2)        NO        State abbreviation

----------------------------------------------------------------------
TABLE: sellers
PURPOSE: Vendor/merchant accounts on the platform.

COLUMN            TYPE          NULLABLE  DESCRIPTION
seller_id         VARCHAR(50)   NO        Surrogate PK
seller_zip_code   VARCHAR(10)   NO        Seller ZIP code
seller_city       VARCHAR(100)  NO        Seller city
seller_state      CHAR(2)       NO        Seller state

----------------------------------------------------------------------
TABLE: products
PURPOSE: Product catalog. Weight and dimensions used for shipping cost.

COLUMN                      TYPE          NULLABLE  DESCRIPTION
product_id                  VARCHAR(50)   NO        Surrogate PK
product_category_name       VARCHAR(100)  YES       Category in Portuguese
product_name_length         SMALLINT      YES       Character count of product name
product_description_length  SMALLINT      YES       Character count of description
product_photos_qty          TINYINT       YES       Number of listing photos
product_weight_g            INT           YES       Weight in grams
product_length_cm           DECIMAL(7,2)  YES       Package length
product_height_cm           DECIMAL(7,2)  YES       Package height
product_width_cm            DECIMAL(7,2)  YES       Package width

----------------------------------------------------------------------
TABLE: orders
PURPOSE: Core transactional table; one row per order placement.

COLUMN                        TYPE        NULLABLE  DESCRIPTION
order_id                      VARCHAR(50) NO        Surrogate PK
customer_id                   VARCHAR(50) NO        FK -> customers
order_status                  VARCHAR(20) NO        created/approved/shipped/delivered/canceled
order_purchase_timestamp      DATETIME    NO        When customer placed the order
order_approved_at             DATETIME    YES       Payment approval timestamp
order_delivered_carrier_date  DATETIME    YES       When seller handed to carrier
order_delivered_customer_date DATETIME    YES       When customer received package
order_estimated_delivery_date DATETIME    NO        Promised delivery date

----------------------------------------------------------------------
TABLE: order_items
PURPOSE: Line items within an order. One order can have multiple items.

COLUMN              TYPE           NULLABLE  DESCRIPTION
order_id            VARCHAR(50)    NO        PK part 1 + FK -> orders
order_item_id       TINYINT        NO        PK part 2; sequence number (1,2,3...)
product_id          VARCHAR(50)    NO        FK -> products
seller_id           VARCHAR(50)    NO        FK -> sellers
shipping_limit_date DATETIME       NO        Deadline for seller to ship
price               DECIMAL(10,2)  NO        Item sale price in BRL
freight_value       DECIMAL(10,2)  NO        Shipping cost in BRL

----------------------------------------------------------------------
TABLE: order_payments
PURPOSE: Payment records. One order can use multiple payment methods.

COLUMN                TYPE           NULLABLE  DESCRIPTION
order_id              VARCHAR(50)    NO        PK part 1 + FK -> orders
payment_sequential    TINYINT        NO        PK part 2; payment number
payment_type          VARCHAR(30)    NO        credit_card/debit_card/voucher/boleto
payment_installments  TINYINT        NO        Number of installments
payment_value         DECIMAL(10,2)  NO        Amount paid in BRL

----------------------------------------------------------------------
TABLE: order_reviews
PURPOSE: Customer satisfaction reviews submitted after delivery.

COLUMN                  TYPE          NULLABLE  DESCRIPTION
review_id               VARCHAR(50)   NO        Surrogate PK
order_id                VARCHAR(50)   NO        FK -> orders
review_score            TINYINT       NO        Star rating (1=worst, 5=best)
review_comment_title    VARCHAR(255)  YES       Short title (optional)
review_comment_message  TEXT          YES       Free text review (optional)
review_creation_date    DATETIME      NO        When review form was sent
review_answer_timestamp DATETIME      YES       When customer submitted review
*/
