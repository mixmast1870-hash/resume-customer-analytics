DROP TABLE IF EXISTS mart_customers;

CREATE TABLE mart_customers AS
WITH customer_orders AS (
    SELECT
        customer_unique_id,
        COUNT(*)                              AS total_orders,
        SUM(order_revenue)                    AS total_revenue,
        SUM(payment_total)                    AS total_payment,
        AVG(order_revenue)                    AS avg_order_value,
        MIN(order_date)                       AS first_order_date,
        MAX(order_date)                       AS last_order_date,
        MAX(order_date) - MIN(order_date)     AS customer_lifetime_days,
        AVG(avg_review_score)                 AS avg_review_score,
        AVG(delivery_days)                    AS avg_delivery_days,
        (ARRAY_AGG(customer_state ORDER BY order_date DESC))[1] AS customer_state,
        (ARRAY_AGG(customer_city  ORDER BY order_date DESC))[1] AS customer_city
    FROM mart_orders
    GROUP BY customer_unique_id
)
SELECT
    customer_unique_id,
    total_orders,
    total_revenue,
    total_payment,
    avg_order_value,
    first_order_date,
    last_order_date,
    customer_lifetime_days,
    (SELECT MAX(order_date) FROM mart_orders) - last_order_date AS recency_days,
    avg_review_score,
    avg_delivery_days,
    customer_state,
    customer_city,
    CASE WHEN total_orders > 1 THEN 1 ELSE 0 END AS is_repeat_customer
FROM customer_orders;

CREATE INDEX idx_mart_customers_unique_id ON mart_customers (customer_unique_id);
CREATE INDEX idx_mart_customers_recency    ON mart_customers (recency_days);
CREATE INDEX idx_mart_customers_orders     ON mart_customers (total_orders);