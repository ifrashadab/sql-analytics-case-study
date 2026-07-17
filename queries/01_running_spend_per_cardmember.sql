-- ============================================================
-- Q1. Running (cumulative) spend per cardmember
-- ------------------------------------------------------------
-- Business question:
--   "How is each cardmember's cumulative spend building over
--    time, and how does each transaction rank within their
--    own history?"
-- Why it matters:
--   Running spend against credit limit powers utilisation
--   alerts, limit-increase offers, and rewards-tier tracking.
-- Concepts: window functions (SUM OVER, ROW_NUMBER),
--           multi-table joins
-- ============================================================

SELECT
    cu.customer_id,
    cu.full_name,
    ca.card_id,
    t.txn_ts,
    t.amount,
    SUM(t.amount) OVER (
        PARTITION BY ca.card_id
        ORDER BY t.txn_ts
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                                            AS running_spend,
    ROW_NUMBER() OVER (
        PARTITION BY ca.card_id
        ORDER BY t.txn_ts
    )                                            AS txn_seq,
    ROUND(
        100.0 * SUM(t.amount) OVER (
            PARTITION BY ca.card_id
            ORDER BY t.txn_ts
        ) / ca.credit_limit, 2
    )                                            AS pct_of_credit_limit
FROM transactions t
JOIN cards     ca ON ca.card_id     = t.card_id
JOIN customers cu ON cu.customer_id = ca.customer_id
ORDER BY ca.card_id, t.txn_ts;
