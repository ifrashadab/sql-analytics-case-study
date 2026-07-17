"""
Zero-setup demo runner.

Loads the generated CSVs into an in-memory SQLite database,
translates the PostgreSQL queries to SQLite dialect, runs all
six, and prints sample output. Lets anyone verify the analysis
without installing PostgreSQL.

    python data/generate_data.py   # once, to create CSVs
    python run_demo.py

(The canonical queries in queries/ are written for PostgreSQL.)
"""

import csv
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).parent
DATA = ROOT / "data"
QUERIES = ROOT / "queries"

con = sqlite3.connect(":memory:")
con.row_factory = sqlite3.Row

con.executescript("""
CREATE TABLE customers (customer_id INT PRIMARY KEY, full_name TEXT, email TEXT,
                        city TEXT, segment TEXT, signup_date TEXT);
CREATE TABLE cards     (card_id INT PRIMARY KEY, customer_id INT, card_type TEXT,
                        credit_limit REAL, issue_date TEXT, is_active TEXT);
CREATE TABLE merchants (merchant_id INT PRIMARY KEY, merchant_name TEXT,
                        category TEXT, city TEXT);
CREATE TABLE products  (product_id INT PRIMARY KEY, product_name TEXT,
                        category TEXT, unit_price REAL);
CREATE TABLE transactions (txn_id INT PRIMARY KEY, card_id INT, merchant_id INT,
                        product_id INT, txn_ts TEXT, amount REAL, channel TEXT);
CREATE INDEX idx_txn_card_ts ON transactions (card_id, txn_ts);
""")

for table in ["customers", "cards", "merchants", "products", "transactions"]:
    with open(DATA / f"{table}.csv") as f:
        rows = list(csv.reader(f))
    header, body = rows[0], rows[1:]
    ph = ",".join("?" * len(header))
    body = [[None if v == "" else v for v in r] for r in body]
    con.executemany(f"INSERT INTO {table} ({','.join(header)}) VALUES ({ph})", body)
print(f"Loaded {con.execute('SELECT COUNT(*) FROM transactions').fetchone()[0]:,} transactions.\n")


def to_sqlite(sql: str) -> str:
    """Translate the small set of PostgreSQL-isms used in queries/ to SQLite."""
    sql = re.sub(r"date_trunc\('month',\s*([\w.]+)\)::date", r"strftime('%Y-%m-01', \1)", sql)
    sql = re.sub(r"EXTRACT\(YEAR\s+FROM\s+([\w.]+)\)", r"CAST(strftime('%Y', \1) AS INT)", sql, flags=re.I)
    sql = re.sub(r"EXTRACT\(MONTH\s+FROM\s+([\w.]+)\)", r"CAST(strftime('%m', \1) AS INT)", sql, flags=re.I)
    sql = re.sub(r"([\w.]+)::date", r"date(\1)", sql)
    return sql


for qfile in sorted(QUERIES.glob("*.sql")):
    sql = qfile.read_text()
    title = next(l for l in sql.splitlines() if l.startswith("-- Q"))
    print("=" * 70)
    print(title.lstrip("- "))
    print("=" * 70)
    cur = con.execute(to_sqlite(sql))
    cols = [d[0] for d in cur.description]
    rows = cur.fetchall()
    print(" | ".join(cols))
    for r in rows[:8]:
        print(" | ".join(str(v)[:18] for v in r))
    print(f"... ({len(rows):,} rows total)\n")
