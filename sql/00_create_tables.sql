-- Пересоздаём таблицы, чтобы файл был идемпотентным
DROP TABLE IF EXISTS order_reviews CASCADE;
DROP TABLE IF EXISTS order_payments CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

-- ------------------------------------------------------------
-- Клиенты
-- ВАЖНО: одна строка = один заказ, а не уникальный человек.
-- Для клиентской аналитики агрегировать по customer_unique_id.
-- ------------------------------------------------------------
CREATE TABLE customers (
    customer_id               VARCHAR(32) PRIMARY KEY,
    customer_unique_id        VARCHAR(32) NOT NULL,
    customer_zip_code_prefix  VARCHAR(5),
    customer_city             VARCHAR(64),
    customer_state            CHAR(2)
);

CREATE INDEX idx_customers_unique_id ON customers (customer_unique_id);

COMMENT ON TABLE customers IS 'Клиенты Olist. Гранулярность — одна строка на заказ.';
COMMENT ON COLUMN customers.customer_id IS 'ID записи о клиенте в рамках заказа (уникален для заказа)';
COMMENT ON COLUMN customers.customer_unique_id IS 'Постоянный ID клиента (использовать для retention/RFM)';

-- ------------------------------------------------------------
-- Заказы
-- ------------------------------------------------------------
CREATE TABLE orders (
    order_id                       VARCHAR(32) PRIMARY KEY,
    customer_id                    VARCHAR(32) NOT NULL,
    order_status                   VARCHAR(20) NOT NULL,
    order_purchase_timestamp       TIMESTAMP,
    order_approved_at              TIMESTAMP,
    order_delivered_carrier_date   TIMESTAMP,
    order_delivered_customer_date  TIMESTAMP,
    order_estimated_delivery_date  TIMESTAMP,
    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);

CREATE INDEX idx_orders_customer_id ON orders (customer_id);
CREATE INDEX idx_orders_purchase_ts ON orders (order_purchase_timestamp);
CREATE INDEX idx_orders_status      ON orders (order_status);

COMMENT ON TABLE orders IS 'Заказы Olist';
COMMENT ON COLUMN orders.order_status IS 'delivered / shipped / canceled / ...';

-- ------------------------------------------------------------
-- Позиции заказов
-- ------------------------------------------------------------
CREATE TABLE order_items (
    order_id            VARCHAR(32) NOT NULL,
    order_item_id       INTEGER     NOT NULL,
    product_id          VARCHAR(32) NOT NULL,
    seller_id           VARCHAR(32) NOT NULL,
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2) NOT NULL,
    freight_value       NUMERIC(10,2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_items_order
        FOREIGN KEY (order_id) REFERENCES orders (order_id)
);

CREATE INDEX idx_items_order_id   ON order_items (order_id);
CREATE INDEX idx_items_product_id ON order_items (product_id);

COMMENT ON TABLE order_items IS 'Позиции заказов. Гранулярность — одна строка на товар в заказе.';

-- ------------------------------------------------------------
-- Платежи
-- ------------------------------------------------------------
CREATE TABLE order_payments (
    order_id             VARCHAR(32) NOT NULL,
    payment_sequential   INTEGER     NOT NULL,
    payment_type         VARCHAR(20),
    payment_installments INTEGER,
    payment_value        NUMERIC(10,2),
    PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT fk_payments_order
        FOREIGN KEY (order_id) REFERENCES orders (order_id)
);

CREATE INDEX idx_payments_order_id ON order_payments (order_id);

COMMENT ON TABLE order_payments IS 'Оплаты по заказам. На один заказ может быть несколько платежей (installments).';

-- ------------------------------------------------------------
-- Отзывы
-- ------------------------------------------------------------
CREATE TABLE order_reviews (
    review_row_id           SERIAL PRIMARY KEY,   -- суррогатный PK
    review_id               VARCHAR(32) NOT NULL,
    order_id                VARCHAR(32) NOT NULL,
    review_score            SMALLINT CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

CREATE INDEX idx_reviews_order_id ON order_reviews (order_id);

COMMENT ON TABLE order_reviews IS 'Отзывы клиентов';