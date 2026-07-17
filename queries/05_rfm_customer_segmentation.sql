-- ============================================================
-- Q5. RFM customer segmentation (Recency, Frequency, Monetary)
-- ------------------------------------------------------------
-- Business question:
--   "Which customers are our champions, which are at risk of
--    churning, and which have already lapsed?"
-- Why it matters:
--   RFM tiers drive targeted campaigns: retention offers for
--   at-risk high spenders, win-back for lapsed premiums.
-- Concepts: CTEs, NTILE window function, CASE-based labelling
-- ============================================================

WITH customer_txn AS (
    SELECT
        cu.customer_id,
        cu.full_name,
        cu.segment,
        MAX(t.txn_ts)                            AS last_txn,
        COUNT(*)                                 AS frequency,
        SUM(t.amount)                            AS monetary
    FROM transactions t
    JOIN cards     ca ON ca.card_id     = t.card_id
    JOIN customers cu ON cu.customer_id = ca.customer_id
    GROUP BY cu.customer_id, cu.full_name, cu.segment
),
scored AS (
    SELECT *,
        NTILE(4) OVER (ORDER BY last_txn DESC)   AS r_score,  -- 1 = most recent
        NTILE(4) OVER (ORDER BY frequency DESC)  AS f_score,
        NTILE(4) OVER (ORDER BY monetary DESC)   AS m_score
    FROM customer_txn
)
SELECT
    customer_id,
    full_name,
    segment,
    last_txn::date                               AS last_txn_date,
    frequency,
    ROUND(monetary, 2)                           AS total_spend,
    CASE
        WHEN r_score = 1 AND f_score <= 2 AND m_score <= 2 THEN 'Champion'
        WHEN r_score <= 2 AND m_score <= 2                 THEN 'Loyal High-Value'
        WHEN r_score >= 3 AND m_score <= 2                 THEN 'At-Risk High-Value'
        WHEN r_score = 4                                   THEN 'Lapsed'
        ELSE 'Regular'
    END                                          AS rfm_tier
FROM scored
ORDER BY monetary DESC;
