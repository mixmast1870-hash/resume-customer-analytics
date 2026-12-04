DROP TABLE IF EXISTS mart_cohort_retention;

CREATE TABLE mart_cohort_retention AS
WITH customer_cohorts AS (
    SELECT
        customer_unique_id,
        DATE_TRUNC('month', MIN(order_date))::DATE AS cohort_month
    FROM mart_orders
    GROUP BY customer_unique_id
),
customer_activity AS (
    SELECT DISTINCT
        o.customer_unique_id,
        c.cohort_month,
        DATE_TRUNC('month', o.order_date)::DATE AS activity_month
    FROM mart_orders o
    JOIN customer_cohorts c USING (customer_unique_id)
),
cohort_activity AS (
    SELECT
        cohort_month,
        activity_month,
        (DATE_PART('year',  activity_month) - DATE_PART('year',  cohort_month)) * 12
      + (DATE_PART('month', activity_month) - DATE_PART('month', cohort_month)) AS month_number,
        COUNT(DISTINCT customer_unique_id) AS active_customers
    FROM customer_activity
    GROUP BY cohort_month, activity_month
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS cohort_customers
    FROM customer_cohorts
    GROUP BY cohort_month
)
SELECT
    ca.cohort_month,
    cs.cohort_customers,
    ca.month_number,
    ca.active_customers,
    ROUND(100.0 * ca.active_customers / cs.cohort_customers, 2) AS retention_rate
FROM cohort_activity ca
JOIN cohort_size cs USING (cohort_month)
ORDER BY ca.cohort_month, ca.month_number;

CREATE INDEX idx_cohort_month       ON mart_cohort_retention (cohort_month);
CREATE INDEX idx_cohort_month_number ON mart_cohort_retention (month_number);