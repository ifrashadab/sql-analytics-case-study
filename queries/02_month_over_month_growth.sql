-- ============================================================
-- Q2. Month-over-month (MoM) spend growth
-- ------------------------------------------------------------
-- Business question:
--   "Is total billed spend on the platform growing, and at
--    what monthly rate?"
-- Why it matters:
--   MoM growth is the headline health metric for a payments
--   portfolio; a dip flags churn or macro slowdown early.
-- Concepts: CTEs, date_trunc, LAG window function
-- ============================================================

WITH monthly AS (
    SELECT
        date_trunc('month', txn_ts)::date        AS month,
        SUM(amount)                              AS total_spend,
        COUNT(*)                                 AS txn_count,
        COUNT(DISTINCT card_id)                  AS active_cards
    FROM transactions
    GROUP BY 1
)
SELECT
    month,
    total_spend,
    txn_count,
    active_cards,
    LAG(total_spend) OVER (ORDER BY month)       AS prev_month_spend,
    ROUND(
        100.0 * (total_spend - LAG(total_spend) OVER (ORDER BY month))
              / NULLIF(LAG(total_spend) OVER (ORDER BY month), 0), 2
    )                                            AS mom_growth_pct
FROM monthly
ORDER BY month;
