-- ============================================================
-- Q4. Cohort retention (signup-month cohorts)
-- ------------------------------------------------------------
-- Business question:
--   "Of customers who signed up in a given month, what share
--    are still transacting 1, 2, 3... months later?"
-- Why it matters:
--   Retention curves separate acquisition-driven growth from
--   genuine engagement, and pinpoint when churn kicks in.
-- Concepts: multiple CTEs, date arithmetic, cohort pivoting
-- ============================================================

WITH cohorts AS (
    SELECT
        customer_id,
        date_trunc('month', signup_date)::date   AS cohort_month
    FROM customers
),
activity AS (
    SELECT DISTINCT
        ca.customer_id,
        date_trunc('month', t.txn_ts)::date      AS active_month
    FROM transactions t
    JOIN cards ca ON ca.card_id = t.card_id
),
cohort_activity AS (
    SELECT
        c.cohort_month,
        (EXTRACT(YEAR  FROM a.active_month) - EXTRACT(YEAR  FROM c.cohort_month)) * 12
      + (EXTRACT(MONTH FROM a.active_month) - EXTRACT(MONTH FROM c.cohort_month))
                                                 AS month_offset,
        a.customer_id
    FROM cohorts c
    JOIN activity a ON a.customer_id = c.customer_id
    WHERE a.active_month >= c.cohort_month
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS n_customers
    FROM cohorts
    GROUP BY cohort_month
)
SELECT
    ca.cohort_month,
    cs.n_customers                               AS cohort_size,
    ca.month_offset,
    COUNT(DISTINCT ca.customer_id)               AS active_customers,
    ROUND(100.0 * COUNT(DISTINCT ca.customer_id) / cs.n_customers, 1)
                                                 AS retention_pct
FROM cohort_activity ca
JOIN cohort_size cs ON cs.cohort_month = ca.cohort_month
WHERE ca.month_offset BETWEEN 0 AND 6
GROUP BY ca.cohort_month, cs.n_customers, ca.month_offset
ORDER BY ca.cohort_month, ca.month_offset;
