CREATE DATABASE IF NOT EXISTS shophub;
USE shophub;

CREATE TABLE IF NOT EXISTS customers (
    customer_id         VARCHAR(50)     NOT NULL,
    customer_unique_id  VARCHAR(50)     NOT NULL,
    customer_zip_code   VARCHAR(10)     NOT NULL,
    customer_city       VARCHAR(100)    NOT NULL,
    customer_state      CHAR(2)         NOT NULL,
    CONSTRAINT pk_customers PRIMARY KEY (customer_id)
);

CREATE TABLE IF NOT EXISTS geolocation (
    geolocation_zip_code    VARCHAR(10)     NOT NULL,
    geolocation_lat         DECIMAL(10, 6)  NOT NULL,
    geolocation_lng         DECIMAL(10, 6)  NOT NULL,
    geolocation_city        VARCHAR(100)    NOT NULL,
    geolocation_state       CHAR(2)         NOT NULL
);

CREATE TABLE IF NOT EXISTS sellers (
    seller_id           VARCHAR(50)     NOT NULL,
    seller_zip_code     VARCHAR(10)     NOT NULL,
    seller_city         VARCHAR(100)    NOT NULL,
    seller_state        CHAR(2)         NOT NULL,
    CONSTRAINT pk_sellers PRIMARY KEY (seller_id)
);

CREATE TABLE IF NOT EXISTS products (
    product_id                  VARCHAR(50)     NOT NULL,
    product_category_name       VARCHAR(100),
    product_name_length         SMALLINT,
    product_description_length  SMALLINT,
    product_photos_qty          TINYINT,
    product_weight_g            INT,
    product_length_cm           DECIMAL(7,2),
    product_height_cm           DECIMAL(7,2),
    product_width_cm            DECIMAL(7,2),
    CONSTRAINT pk_products PRIMARY KEY (product_id)
);

CREATE TABLE IF NOT EXISTS orders (
    order_id                        VARCHAR(50)     NOT NULL,
    customer_id                     VARCHAR(50)     NOT NULL,
    order_status                    VARCHAR(20)     NOT NULL,
    order_purchase_timestamp        DATETIME        NOT NULL,
    order_approved_at               DATETIME,
    order_delivered_carrier_date    DATETIME,
    order_delivered_customer_date   DATETIME,
    order_estimated_delivery_date   DATETIME        NOT NULL,
    CONSTRAINT pk_orders          PRIMARY KEY (order_id),
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE IF NOT EXISTS order_items (
    order_id            VARCHAR(50)     NOT NULL,
    order_item_id       TINYINT         NOT NULL,
    product_id          VARCHAR(50)     NOT NULL,
    seller_id           VARCHAR(50)     NOT NULL,
    shipping_limit_date DATETIME        NOT NULL,
    price               DECIMAL(10, 2)  NOT NULL,
    freight_value       DECIMAL(10, 2)  NOT NULL,
    CONSTRAINT pk_order_items   PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_items_order   FOREIGN KEY (order_id)   REFERENCES orders(order_id),
    CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT fk_items_seller  FOREIGN KEY (seller_id)  REFERENCES sellers(seller_id)
);

CREATE TABLE IF NOT EXISTS order_payments (
    order_id             VARCHAR(50)    NOT NULL,
    payment_sequential   TINYINT        NOT NULL,
    payment_type         VARCHAR(30)    NOT NULL,
    payment_installments TINYINT        NOT NULL,
    payment_value        DECIMAL(10, 2) NOT NULL,
    CONSTRAINT pk_payments       PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

CREATE TABLE IF NOT EXISTS order_reviews (
    review_id               VARCHAR(50)  NOT NULL,
    order_id                VARCHAR(50)  NOT NULL,
    review_score            TINYINT      NOT NULL,
    review_comment_title    VARCHAR(255),
    review_comment_message  TEXT,
    review_creation_date    DATETIME     NOT NULL,
    review_answer_timestamp DATETIME,
    CONSTRAINT pk_reviews        PRIMARY KEY (review_id),
    CONSTRAINT fk_reviews_order  FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
