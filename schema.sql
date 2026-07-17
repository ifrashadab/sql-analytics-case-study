-- ============================================================
-- SQL Analytics Case Study — Transaction & Customer Insights
-- Relational schema (PostgreSQL)
-- 5 linked tables: customers, cards, merchants, products, transactions
-- ============================================================

DROP TABLE IF EXISTS transactions CASCADE;
DROP TABLE IF EXISTS cards CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS merchants CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

CREATE TABLE customers (
    customer_id     SERIAL PRIMARY KEY,
    full_name       VARCHAR(100) NOT NULL,
    email           VARCHAR(120) UNIQUE NOT NULL,
    city            VARCHAR(60),
    segment         VARCHAR(20) NOT NULL
                    CHECK (segment IN ('Retail', 'Premium', 'Corporate')),
    signup_date     DATE NOT NULL
);

CREATE TABLE cards (
    card_id         SERIAL PRIMARY KEY,
    customer_id     INT NOT NULL REFERENCES customers(customer_id),
    card_type       VARCHAR(20) NOT NULL
                    CHECK (card_type IN ('Gold', 'Platinum', 'Corporate')),
    credit_limit    NUMERIC(12,2) NOT NULL,
    issue_date      DATE NOT NULL,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE merchants (
    merchant_id     SERIAL PRIMARY KEY,
    merchant_name   VARCHAR(100) NOT NULL,
    category        VARCHAR(40) NOT NULL,   -- e.g. Grocery, Travel, Dining
    city            VARCHAR(60)
);

CREATE TABLE products (
    product_id      SERIAL PRIMARY KEY,
    product_name    VARCHAR(100) NOT NULL,
    category        VARCHAR(40) NOT NULL,
    unit_price      NUMERIC(10,2) NOT NULL
);

CREATE TABLE transactions (
    txn_id          BIGSERIAL PRIMARY KEY,
    card_id         INT NOT NULL REFERENCES cards(card_id),
    merchant_id     INT NOT NULL REFERENCES merchants(merchant_id),
    product_id      INT REFERENCES products(product_id),
    txn_ts          TIMESTAMP NOT NULL,
    amount          NUMERIC(10,2) NOT NULL CHECK (amount > 0),
    channel         VARCHAR(10) NOT NULL
                    CHECK (channel IN ('POS', 'Online', 'UPI'))
);

-- Indexes tuned for the analytics workload
CREATE INDEX idx_txn_card_ts   ON transactions (card_id, txn_ts);
CREATE INDEX idx_txn_merchant  ON transactions (merchant_id);
CREATE INDEX idx_txn_ts        ON transactions (txn_ts);
CREATE INDEX idx_cards_customer ON cards (customer_id);
