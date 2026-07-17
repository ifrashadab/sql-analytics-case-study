-- ============================================================
-- Q3. Top-merchant contribution to total spend
-- ------------------------------------------------------------
-- Business question:
--   "Which merchants drive the most billed spend, what share
--    of total volume do they represent, and how concentrated
--    is the portfolio?"
-- Why it matters:
--   Merchant concentration informs partnership negotiations,
--   co-brand offers, and risk exposure if a top merchant exits.
-- Concepts: CTEs, aggregate + window mix, cumulative share
-- ============================================================

WITH merchant_spend AS (
    SELECT
        m.merchant_id,
        m.merchant_name,
        m.category,
        SUM(t.amount)                            AS total_spend,
        COUNT(*)                                 AS txn_count,
        COUNT(DISTINCT t.card_id)                AS unique_cards
    FROM transactions t
    JOIN merchants m ON m.merchant_id = t.merchant_id
    GROUP BY m.merchant_id, m.merchant_name, m.category
)
SELECT
    RANK() OVER (ORDER BY total_spend DESC)      AS spend_rank,
    merchant_name,
    category,
    total_spend,
    txn_count,
    unique_cards,
    ROUND(100.0 * total_spend / SUM(total_spend) OVER (), 2)
                                                 AS pct_of_total,
    ROUND(100.0 * SUM(total_spend) OVER (ORDER BY total_spend DESC)
               / SUM(total_spend) OVER (), 2)    AS cumulative_pct
FROM merchant_spend
ORDER BY total_spend DESC
LIMIT 15;
