# SQL Analytics Case Study — Transaction & Customer Insights

A business-analytics case study on a credit-card transaction dataset, built in **PostgreSQL** using **window functions, CTEs, and multi-table joins**. The project models a 5-table relational schema and answers stakeholder-style questions a payments analytics team would actually face: spend growth, merchant concentration, cohort retention, and customer segmentation.

## Schema (5 linked tables)

```
customers (500)  ──<  cards (645)  ──<  transactions (~42,700)
                                          >── merchants (60)
                                          >── products (40)
```

| Table | Purpose | Key columns |
|---|---|---|
| `customers` | Cardmember master, signup cohorts, segment (Retail / Premium / Corporate) | `customer_id`, `segment`, `signup_date` |
| `cards` | Issued cards, credit limits (some customers hold 2 cards) | `card_id`, `customer_id`, `credit_limit` |
| `merchants` | Merchant master across 8 spend categories | `merchant_id`, `category` |
| `products` | Product catalogue linked to categories | `product_id`, `unit_price` |
| `transactions` | Fact table: timestamped card spends with channel (POS / Online / UPI) | `txn_id`, `card_id`, `merchant_id`, `txn_ts`, `amount` |

Indexes on `(card_id, txn_ts)`, `merchant_id`, and `txn_ts` support the analytics workload.

Data is **synthetic but behaviourally realistic** — generated with a seeded script (`data/generate_data.py`) that builds in monthly signup cohorts, a ~3%/month platform growth trend, weekend spending uplift, and a natural churn pattern (~25% of customers lapse after 2–6 active months). This makes retention and growth queries produce meaningful, non-flat results.

## Queries — business purpose and insight

### Q1 — Running spend per cardmember (`01_running_spend_per_cardmember.sql`)
**Question:** How does each cardmember's cumulative spend build over time, and where does it sit against their credit limit?
**Technique:** `SUM(...) OVER (PARTITION BY card_id ORDER BY txn_ts)`, `ROW_NUMBER()`, 3-table join.
**Insight:** Cumulative spend as a % of credit limit is the input for utilisation alerts and limit-increase offers — several Retail cardmembers cross 10% of limit within their first month, an early signal for proactive limit review.

### Q2 — Month-over-month growth (`02_month_over_month_growth.sql`)
**Question:** Is total billed spend growing, and at what rate?
**Technique:** monthly rollup CTE + `LAG()` with `NULLIF` guard.
**Insight:** Early months show steep MoM growth (acquisition-driven, as cohorts stack), which settles to a steadier single-to-low-double-digit rate once the customer base matures — a classic pattern where growth shifts from acquisition to engagement. Active-card counts alongside spend distinguish "more customers" from "more spend per customer."

### Q3 — Top-merchant contribution (`03_top_merchant_contribution.sql`)
**Question:** Which merchants drive spend, and how concentrated is the portfolio?
**Technique:** CTE aggregate + `RANK()`, share-of-total and cumulative share via window over the full partition.
**Insight:** The top 15 of 60 merchants account for roughly a quarter of total billed spend with no single merchant above ~2% — a healthy, low-concentration portfolio; partnership strategy should target category leaders rather than fret about single-merchant risk.

### Q4 — Cohort retention (`04_cohort_retention.sql`)
**Question:** Of customers who signed up in a given month, what share still transact N months later?
**Technique:** three chained CTEs (cohort assignment → monthly activity → month-offset join), date arithmetic.
**Insight:** Retention holds near 100% through month 4 and then steps down toward ~85% by month 6 as the lapsing pattern kicks in — pointing retention campaigns at the month-4-to-6 window rather than onboarding.

### Q5 — RFM customer segmentation (`05_rfm_customer_segmentation.sql`)
**Question:** Who are the champions, who is at risk, who has lapsed?
**Technique:** `NTILE(4)` quartile scoring on recency / frequency / monetary, CASE-based tiering.
**Insight:** The "At-Risk High-Value" tier — high historical spend, fading recency — is the highest-ROI retention target: fewer customers than the lapsed pool, far more recoverable spend. Corporate cardmembers dominate the top monetary quartile as expected.

### Q6 — Category spend mix by segment (`06_category_spend_by_segment.sql`)
**Question:** Do Premium/Corporate members spend differently across categories than Retail?
**Technique:** 4-table join, `GROUP BY` with a windowed share-of-segment (`SUM(SUM(...)) OVER (PARTITION BY segment)`).
**Insight:** Corporate average transaction values run ~4–5× Retail, with Travel and Electronics leading the Corporate mix — supporting segment-specific rewards design (e.g. travel multipliers on Corporate/Platinum cards).

## How to run

**Option A — PostgreSQL (canonical):**
```bash
cd data && python generate_data.py          # writes 5 CSVs
createdb carddb
psql -d carddb -f ../schema.sql
psql -d carddb -f load_data.sql
psql -d carddb -f ../queries/02_month_over_month_growth.sql
```

**Option B — zero-setup demo (SQLite):**
```bash
python data/generate_data.py
python run_demo.py                          # loads CSVs in-memory, runs all 6 queries
```
`run_demo.py` translates the handful of PostgreSQL-specific expressions (`date_trunc`, `EXTRACT`, `::date` casts) to SQLite so anyone can verify results without a Postgres install. The files in `queries/` are the canonical PostgreSQL versions.

## Project structure

```
├── schema.sql                  # 5-table PostgreSQL schema + indexes
├── data/
│   ├── generate_data.py        # seeded synthetic data generator
│   └── load_data.sql           # psql \copy loader
├── queries/
│   ├── 01_running_spend_per_cardmember.sql
│   ├── 02_month_over_month_growth.sql
│   ├── 03_top_merchant_contribution.sql
│   ├── 04_cohort_retention.sql
│   ├── 05_rfm_customer_segmentation.sql
│   └── 06_category_spend_by_segment.sql
└── run_demo.py                 # SQLite verification runner
```
