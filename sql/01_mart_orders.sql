DROP TABLE IF EXISTS mart_orders;

CREATE TABLE mart_orders AS
WITH order_items_agg AS (
    -- агрегируем позиции заказа до одной строки
    SELECT
        order_id,
        COUNT(*)                              AS items_count,
        SUM(price)                            AS items_price,
        SUM(freight_value)                    AS freight_total,
        SUM(price + freight_value)            AS order_revenue
    FROM order_items
    GROUP BY order_id
),
order_payments_agg AS (
    -- на один заказ может быть несколько платежей (installments)
    SELECT
        order_id,
        SUM(payment_value)                    AS payment_total,
        COUNT(*)                              AS payments_count,
        MAX(payment_installments)             AS max_installments
    FROM order_payments
    GROUP BY order_id
),
order_reviews_agg AS (
    -- review_id/order_id в Olist не уникальны, поэтому агрегируем
    SELECT
        order_id,
        AVG(review_score)::NUMERIC(3,2)       AS avg_review_score,
        COUNT(*)                              AS reviews_count
    FROM order_reviews
    GROUP BY order_id
)
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,                     -- ключ клиентской аналитики!
    c.customer_state,
    c.customer_city,
    o.order_status,
    o.order_purchase_timestamp::DATE          AS order_date,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    -- дни доставки (NULL, если не доставлено)
    (o.order_delivered_customer_date::DATE
        - o.order_purchase_timestamp::DATE)   AS delivery_days,
    -- опоздание относительно обещанного срока
    (o.order_delivered_customer_date::DATE
        - o.order_estimated_delivery_date::DATE) AS delivery_delay_days,
    COALESCE(i.items_count, 0)                AS items_count,
    COALESCE(i.items_price, 0)                AS items_price,
    COALESCE(i.freight_total, 0)              AS freight_total,
    COALESCE(i.order_revenue, 0)              AS order_revenue,
    COALESCE(p.payment_total, 0)              AS payment_total,
    COALESCE(p.payments_count, 0)             AS payments_count,
    COALESCE(p.max_installments, 0)           AS max_installments,
    r.avg_review_score,
    COALESCE(r.reviews_count, 0)              AS reviews_count
FROM orders o
JOIN customers c
    ON c.customer_id = o.customer_id
LEFT JOIN order_items_agg i
    ON i.order_id = o.order_id
LEFT JOIN order_payments_agg p
    ON p.order_id = o.order_id
LEFT JOIN order_reviews_agg r
    ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp IS NOT NULL;

CREATE INDEX idx_mart_orders_customer_unique_id ON mart_orders (customer_unique_id);
CREATE INDEX idx_mart_orders_order_date         ON mart_orders (order_date);
CREATE INDEX idx_mart_orders_order_status       ON mart_orders (order_status);