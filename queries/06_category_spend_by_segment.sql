-- ============================================================
-- Q6. Category spend mix by customer segment
-- ------------------------------------------------------------
-- Business question:
--   "Do Premium and Corporate cardmembers spend differently
--    across merchant categories than Retail cardmembers?"
-- Why it matters:
--   Category mix by segment shapes rewards design (e.g. travel
--   multipliers for Premium) and merchant partnership targets.
-- Concepts: multi-table joins, GROUP BY, share-of-wallet via
--           window function over partition
-- ============================================================

SELECT
    cu.segment,
    m.category,
    SUM(t.amount)                                AS total_spend,
    COUNT(*)                                     AS txn_count,
    ROUND(AVG(t.amount), 2)                      AS avg_txn_value,
    ROUND(
        100.0 * SUM(t.amount)
              / SUM(SUM(t.amount)) OVER (PARTITION BY cu.segment), 2
    )                                            AS pct_of_segment_spend
FROM transactions t
JOIN merchants  m  ON m.merchant_id  = t.merchant_id
JOIN cards      ca ON ca.card_id     = t.card_id
JOIN customers  cu ON cu.customer_id = ca.customer_id
GROUP BY cu.segment, m.category
ORDER BY cu.segment, total_spend DESC;
