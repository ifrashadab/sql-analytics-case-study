-- Load CSVs into PostgreSQL (run from psql, inside the data/ directory):
--   psql -d carddb -f ../schema.sql
--   psql -d carddb -f load_data.sql

\copy customers    (customer_id, full_name, email, city, segment, signup_date)              FROM 'customers.csv'    WITH (FORMAT csv, HEADER true);
\copy cards        (card_id, customer_id, card_type, credit_limit, issue_date, is_active)   FROM 'cards.csv'        WITH (FORMAT csv, HEADER true);
\copy merchants    (merchant_id, merchant_name, category, city)                             FROM 'merchants.csv'    WITH (FORMAT csv, HEADER true);
\copy products     (product_id, product_name, category, unit_price)                         FROM 'products.csv'     WITH (FORMAT csv, HEADER true);
\copy transactions (txn_id, card_id, merchant_id, product_id, txn_ts, amount, channel)      FROM 'transactions.csv' WITH (FORMAT csv, HEADER true, NULL '');

-- Reset sequences after explicit-ID load
SELECT setval('customers_customer_id_seq', (SELECT MAX(customer_id) FROM customers));
SELECT setval('cards_card_id_seq',         (SELECT MAX(card_id)     FROM cards));
SELECT setval('merchants_merchant_id_seq', (SELECT MAX(merchant_id) FROM merchants));
SELECT setval('products_product_id_seq',   (SELECT MAX(product_id)  FROM products));
SELECT setval('transactions_txn_id_seq',   (SELECT MAX(txn_id)      FROM transactions));
