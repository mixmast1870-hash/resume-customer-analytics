DROP TABLE IF EXISTS mart_rfm;

CREATE TABLE mart_rfm AS
WITH base AS (
    SELECT
        customer_unique_id,
        recency_days,
        total_orders,
        total_payment
    FROM mart_customers
),
scored AS (
    SELECT
        customer_unique_id,
        recency_days,
        total_orders,
        total_payment,
        -- R: меньше дней = лучше, поэтому сортируем по убыванию recency
        NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,
        -- F: больше заказов = лучше
        NTILE(4) OVER (ORDER BY total_orders ASC)  AS f_score,
        -- M: больше денег = лучше
        NTILE(4) OVER (ORDER BY total_payment ASC) AS m_score
    FROM base
)
SELECT
    customer_unique_id,
    recency_days,
    total_orders,
    total_payment,
    r_score,
    f_score,
    m_score,
    CONCAT(r_score, f_score, m_score) AS rfm_cell,
    CASE
        WHEN r_score = 4 AND f_score >= 3 AND m_score >= 3 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3                  THEN 'Loyal'
        WHEN r_score >= 3 AND f_score <= 2                  THEN 'Potential Loyalist'
        WHEN r_score = 2 AND f_score >= 3                   THEN 'At Risk'
        WHEN r_score = 1 AND f_score >= 3                   THEN 'Cant Lose Them'
        WHEN r_score = 1 AND f_score <= 2                   THEN 'Lost'
        ELSE 'Hibernating'
    END AS rfm_segment
FROM scored;

CREATE INDEX idx_rfm_segment ON mart_rfm (rfm_segment);
CREATE INDEX idx_rfm_customer ON mart_rfm (customer_unique_id);