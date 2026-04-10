"""Generate sample data for the ecommerce ETL portfolio project.

Outputs
- dim_user_sample.csv
- dim_product_sample.csv
- raw_user_event_log_sample.csv

This script is intentionally simple but real enough to support the portfolio claims:
- 50 users
- 20 products
- ~1,600 raw events
- duplicate event_id rows included
- delayed ingestion / updated_at variation included
"""

from __future__ import annotations

import csv
import random
import string
from collections import defaultdict
from datetime import datetime, timedelta
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
USER_CSV = BASE_DIR / "dim_user_sample.csv"
PRODUCT_CSV = BASE_DIR / "dim_product_sample.csv"
RAW_CSV = BASE_DIR / "raw_user_event_log_sample.csv"

random.seed(42)

USER_COUNT = 50
PRODUCT_COUNT = 20
SESSION_COUNT = 260
TARGET_RAW_ROWS = 1600
START_TIME = datetime(2026, 3, 10, 9, 0, 0)

MEMBERSHIP_LEVELS = ["basic", "silver", "gold"]
BRANDS = ["Musinsa", "Nike", "Adidas", "LG", "Samsung", "Topten", "New Balance"]
CATEGORIES = ["C10", "C20", "C30", "C40"]
PRODUCT_NAMES = ["백팩", "텀블러", "스니커즈", "후드티", "모니터", "마우스", "재킷"]
DEVICES = ["mobile", "desktop"]
OS_TYPES = ["ios", "android", "windows", "macos"]
BROWSERS = ["chrome", "safari", "edge"]
REFERRERS = ["google.com", "naver.com", "direct"]
COUNTRIES = ["KR", "US"]


def rand_id(prefix: str, length: int = 10) -> str:
    chars = "0123456789ABCDEF"
    return prefix + "".join(random.choice(chars) for _ in range(length))


def generate_users() -> list[dict]:
    rows = []
    for i in range(1, USER_COUNT + 1):
        signup = (START_TIME.date() - timedelta(days=random.randint(30, 365))).isoformat()
        membership = random.choices(MEMBERSHIP_LEVELS, weights=[0.6, 0.25, 0.15], k=1)[0]
        rows.append(
            {
                "user_id": f"U{i:04d}",
                "signup_date": signup,
                "membership_level": membership,
            }
        )
    return rows


def generate_products() -> list[dict]:
    rows = []
    for i in range(1, PRODUCT_COUNT + 1):
        brand = random.choice(BRANDS)
        name = random.choice(PRODUCT_NAMES)
        category = random.choice(CATEGORIES)
        price = random.choice([19900, 29900, 49900, 79900, 129000])
        rows.append(
            {
                "product_id": f"P{i:04d}",
                "product_name": f"{brand} {name} {i}",
                "category_id": category,
                "brand_name": brand,
                "list_price": price,
            }
        )
    return rows


def generate_session_events(users: list[dict], products: list[dict]) -> list[dict]:
    rows: list[dict] = []
    event_pool: list[dict] = []

    for _ in range(SESSION_COUNT):
        user = random.choice(users)
        session_id = rand_id("S", 10)
        product = random.choice(products)
        base = START_TIME + timedelta(minutes=random.randint(0, 60 * 24 * 10))

        flow = ["page_view", "product_view"]
        if random.random() < 0.57:
            flow.append("add_to_cart")
            if random.random() < 0.84:
                flow.append("purchase")
            elif random.random() < 0.4:
                flow.append("payment_failed")
        if random.random() < 0.55:
            flow.insert(random.randint(1, len(flow)), "search")

        for idx, event_type in enumerate(flow):
            event_time = base + timedelta(seconds=idx * random.randint(20, 180))
            ingest_delay = timedelta(minutes=random.randint(1, 20))
            update_delay = ingest_delay + timedelta(minutes=random.randint(0, 5))
            price = ""
            quantity = ""
            order_id = ""
            payment_status = ""
            product_id = ""
            category_id = ""
            page_url = "/"

            if event_type in {"product_view", "add_to_cart", "purchase", "payment_failed"}:
                product_id = product["product_id"]
                category_id = product["category_id"]
                price = product["list_price"]
                page_url = f"/product/{product_id}"
            if event_type == "add_to_cart":
                quantity = random.choice([1, 1, 1, 2, 2, 3])
            if event_type in {"purchase", "payment_failed"}:
                quantity = random.choice([1, 1, 2])
                order_id = rand_id("O", 8)
                payment_status = "success" if event_type == "purchase" else "failed"
            if event_type == "search":
                page_url = "/search?q=item"

            event = {
                "event_id": rand_id("E", 12),
                "event_time": event_time.strftime("%Y-%m-%d %H:%M:%S"),
                "ingested_at": (event_time + ingest_delay).strftime("%Y-%m-%d %H:%M:%S"),
                "updated_at": (event_time + update_delay).strftime("%Y-%m-%d %H:%M:%S"),
                "user_id": user["user_id"],
                "session_id": session_id,
                "event_type": event_type,
                "product_id": product_id,
                "category_id": category_id,
                "price": price,
                "quantity": quantity,
                "page_url": page_url,
                "referrer_url": random.choice(REFERRERS),
                "device_type": random.choice(DEVICES),
                "os_type": random.choice(OS_TYPES),
                "browser_type": random.choice(BROWSERS),
                "country_code": random.choice(COUNTRIES),
                "order_id": order_id,
                "payment_status": payment_status,
                "is_deleted": False,
            }
            rows.append(event)
            event_pool.append(event)

    while len(rows) < TARGET_RAW_ROWS:
        src = random.choice(event_pool)
        newer = src.copy()
        base_updated = datetime.strptime(src["updated_at"], "%Y-%m-%d %H:%M:%S")
        base_ingested = datetime.strptime(src["ingested_at"], "%Y-%m-%d %H:%M:%S")
        delta = timedelta(minutes=random.randint(1, 30))
        newer["ingested_at"] = (base_ingested + delta).strftime("%Y-%m-%d %H:%M:%S")
        newer["updated_at"] = (base_updated + delta).strftime("%Y-%m-%d %H:%M:%S")
        rows.append(newer)

    return rows[:TARGET_RAW_ROWS]


def write_csv(path: Path, rows: list[dict]) -> None:
    if not rows:
        raise ValueError(f"No rows to write for {path.name}")
    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)


def main() -> None:
    users = generate_users()
    products = generate_products()
    events = generate_session_events(users, products)

    write_csv(USER_CSV, users)
    write_csv(PRODUCT_CSV, products)
    write_csv(RAW_CSV, events)

    distinct_event_ids = len({row["event_id"] for row in events})
    event_type_counts = defaultdict(int)
    for row in events:
        event_type_counts[row["event_type"]] += 1

    print("Generated files:")
    print(f"- {USER_CSV.name}: {len(users)} rows")
    print(f"- {PRODUCT_CSV.name}: {len(products)} rows")
    print(f"- {RAW_CSV.name}: {len(events)} rows")
    print(f"- distinct event_id: {distinct_event_ids}")
    print("- event_type counts:")
    for key, value in sorted(event_type_counts.items()):
        print(f"  * {key}: {value}")


if __name__ == "__main__":
    main()
