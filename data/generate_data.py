"""
Synthetic data generator for the SQL Analytics Case Study.

Generates realistic credit-card transaction data as CSVs:
  - 500 customers (signup cohorts spread over Jan 2024 – Jun 2025)
  - ~650 cards (some customers hold 2 cards)
  - 60 merchants across 8 categories
  - 40 products
  - ~40,000 transactions (Jan 2024 – Jul 2025) with:
      * weekend spending uplift
      * gradual month-over-month growth trend
      * a natural churn pattern (some cohorts go inactive)

Deterministic (seeded) so results are reproducible.
Usage: python generate_data.py   ->  writes CSVs into ./
"""

import csv
import random
from datetime import date, datetime, timedelta

random.seed(42)

OUT = "."

FIRST = ["Aarav","Ifra","Rohan","Priya","Kabir","Ananya","Dev","Sana","Arjun","Mira",
         "Vikram","Neha","Ishaan","Zoya","Aditya","Riya","Kunal","Tara","Yash","Nisha"]
LAST = ["Sharma","Shadab","Mehta","Gupta","Khan","Iyer","Reddy","Singh","Das","Kapoor",
        "Bose","Nair","Chopra","Joshi","Verma"]
CITIES = ["Delhi","Mumbai","Bengaluru","Gurgaon","Pune","Hyderabad","Chennai","Kolkata"]
SEGMENTS = [("Retail", 0.6), ("Premium", 0.3), ("Corporate", 0.1)]
CARD_TYPES = {"Retail": "Gold", "Premium": "Platinum", "Corporate": "Corporate"}
MERCHANT_CATS = ["Grocery","Dining","Travel","Fuel","Electronics","Fashion","Healthcare","Entertainment"]
CHANNELS = [("POS", 0.45), ("Online", 0.35), ("UPI", 0.20)]

def weighted(pairs):
    r = random.random(); acc = 0
    for v, w in pairs:
        acc += w
        if r <= acc:
            return v
    return pairs[-1][0]

# ---------- customers ----------
customers = []
for cid in range(1, 501):
    seg = weighted(SEGMENTS)
    # signup cohorts: Jan 2024 .. Jun 2025
    month_offset = random.randint(0, 17)
    signup = date(2024, 1, 1) + timedelta(days=month_offset * 30 + random.randint(0, 27))
    name = f"{random.choice(FIRST)} {random.choice(LAST)}"
    customers.append({
        "customer_id": cid,
        "full_name": name,
        "email": f"{name.lower().replace(' ', '.')}.{cid}@example.com",
        "city": random.choice(CITIES),
        "segment": seg,
        "signup_date": signup.isoformat(),
    })

# ---------- cards ----------
cards = []
card_id = 0
for c in customers:
    n_cards = 2 if random.random() < 0.3 else 1
    for _ in range(n_cards):
        card_id += 1
        base = {"Retail": 100000, "Premium": 400000, "Corporate": 800000}[c["segment"]]
        cards.append({
            "card_id": card_id,
            "customer_id": c["customer_id"],
            "card_type": CARD_TYPES[c["segment"]],
            "credit_limit": base + random.randint(0, 10) * 25000,
            "issue_date": c["signup_date"],
            "is_active": "true" if random.random() > 0.05 else "false",
        })

# ---------- merchants ----------
merchants = []
for mid in range(1, 61):
    cat = MERCHANT_CATS[(mid - 1) % len(MERCHANT_CATS)]
    merchants.append({
        "merchant_id": mid,
        "merchant_name": f"{cat} Hub {mid}",
        "category": cat,
        "city": random.choice(CITIES),
    })

# ---------- products ----------
products = []
for pid in range(1, 41):
    cat = MERCHANT_CATS[(pid - 1) % len(MERCHANT_CATS)]
    products.append({
        "product_id": pid,
        "product_name": f"{cat} Item {pid}",
        "category": cat,
        "unit_price": round(random.uniform(100, 5000), 2),
    })

merch_by_cat = {}
for m in merchants:
    merch_by_cat.setdefault(m["category"], []).append(m["merchant_id"])
prod_by_cat = {}
for p in products:
    prod_by_cat.setdefault(p["category"], []).append(p["product_id"])

# ---------- transactions ----------
SEG_SPEND = {"Retail": (300, 4000), "Premium": (800, 12000), "Corporate": (2000, 30000)}
END = date(2025, 7, 31)

transactions = []
txn_id = 0
cust_by_id = {c["customer_id"]: c for c in customers}

for card in cards:
    cust = cust_by_id[card["customer_id"]]
    signup = date.fromisoformat(cust["signup_date"])
    # churn: ~25% of customers stop transacting after 2-6 active months
    churned = random.random() < 0.25
    active_months = random.randint(2, 6) if churned else 99
    lo, hi = SEG_SPEND[cust["segment"]]
    # transactions per month scales slightly upward over time (growth trend)
    d = signup
    month_idx = 0
    while d <= END and month_idx < active_months:
        growth = 1 + 0.03 * ((d.year - 2024) * 12 + d.month - 1)   # ~3%/mo platform growth
        n_txn = max(1, int(random.gauss(6, 2) * growth))
        for _ in range(n_txn):
            day = min(random.randint(1, 28), 28)
            ts = datetime(d.year, d.month, day,
                          random.randint(8, 23), random.randint(0, 59))
            # weekend uplift
            amt_mult = 1.25 if ts.weekday() >= 5 else 1.0
            cat = random.choice(MERCHANT_CATS)
            txn_id += 1
            transactions.append({
                "txn_id": txn_id,
                "card_id": card["card_id"],
                "merchant_id": random.choice(merch_by_cat[cat]),
                "product_id": random.choice(prod_by_cat[cat]) if random.random() > 0.2 else "",
                "txn_ts": ts.isoformat(sep=" "),
                "amount": round(random.uniform(lo, hi) * amt_mult, 2),
                "channel": weighted(CHANNELS),
            })
        # advance one month
        month_idx += 1
        d = (d.replace(day=1) + timedelta(days=32)).replace(day=1)

def dump(name, rows):
    with open(f"{OUT}/{name}.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=rows[0].keys())
        w.writeheader()
        w.writerows(rows)
    print(f"{name}: {len(rows)} rows")

dump("customers", customers)
dump("cards", cards)
dump("merchants", merchants)
dump("products", products)
dump("transactions", transactions)
