"""Download the real Olist Brazilian E-Commerce CSVs and load DuckDB (dev) + optional Postgres (prod).

Usage:
  python3 scripts/download_data.py                 # download CSVs + load dev DuckDB (2016-09..2018-07)
  python3 scripts/download_data.py --include-aug   # also load held-back 2018-08 batch (Episode 18 incremental)
  python3 scripts/download_data.py --postgres      # also load Postgres prod database (uses OLIST_PG_* env vars)
"""
import argparse
import os
import pathlib
import urllib.request

import duckdb

BASE_URL = (
    "https://huggingface.co/datasets/"
    "miminmoons/olist-ecommerce-for-delivery-and-review-prediction/resolve/main/data"
)

RAW_TABLES = [
    ("olist_orders_dataset", "olist_orders_dataset.csv"),
    ("olist_order_items_dataset", "olist_order_items_dataset.csv"),
    ("olist_order_payments_dataset", "olist_order_payments_dataset.csv"),
    ("olist_order_reviews_dataset", "olist_order_reviews_dataset.csv"),
    ("olist_customers_dataset", "olist_customers_dataset.csv"),
    ("olist_products_dataset", "olist_products_dataset.csv"),
    ("olist_sellers_dataset", "olist_sellers_dataset.csv"),
    ("olist_geolocation_dataset", "olist_geolocation_dataset.csv"),
]
SEED_FILE = "product_category_name_translation.csv"

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data" / "raw"
SEEDS_DIR = ROOT / "seeds"
DUCKDB_PATH = ROOT / "warehouse" / "olist_dev.duckdb"


def download_all() -> None:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    SEEDS_DIR.mkdir(parents=True, exist_ok=True)
    for _, fname in RAW_TABLES:
        dst = DATA_DIR / fname
        if not dst.exists() or dst.stat().st_size == 0:
            print(f"Downloading {fname} ...")
            urllib.request.urlretrieve(f"{BASE_URL}/{fname}", dst)
    seed_dst = SEEDS_DIR / SEED_FILE
    if not seed_dst.exists() or seed_dst.stat().st_size == 0:
        print(f"Downloading seed {SEED_FILE} ...")
        urllib.request.urlretrieve(f"{BASE_URL}/{SEED_FILE}", seed_dst)


def load_duckdb(include_aug: bool = False) -> None:
    DUCKDB_PATH.parent.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(DUCKDB_PATH))
    con.execute("CREATE SCHEMA IF NOT EXISTS raw;")
    for table, fname in RAW_TABLES:
        csv_path = (DATA_DIR / fname).as_posix()
        if table == "olist_orders_dataset" and not include_aug:
            con.execute(
                f"""
                CREATE OR REPLACE TABLE raw.{table} AS
                SELECT *
                FROM read_csv_auto('{csv_path}', header=true)
                WHERE CAST(order_purchase_timestamp AS TIMESTAMP) < TIMESTAMP '2018-08-01 00:00:00';
                """
            )
        else:
            con.execute(
                f"""
                CREATE OR REPLACE TABLE raw.{table} AS
                SELECT *
                FROM read_csv_auto('{csv_path}', header=true);
                """
            )
        cnt = con.execute(f"SELECT COUNT(*) FROM raw.{table}").fetchone()[0]
        print(f"  DuckDB raw.{table:<32s} -> {cnt:>10,d} rows")
    con.close()


def load_postgres(include_aug: bool = False) -> None:
    import psycopg2

    conn = psycopg2.connect(
        host=os.environ.get("OLIST_PG_HOST", "localhost"),
        port=int(os.environ.get("OLIST_PG_PORT", "5432")),
        dbname=os.environ.get("OLIST_PG_DB", "olist_prod"),
        user=os.environ.get("OLIST_PG_USER", "olist"),
        password=os.environ.get("OLIST_PG_PASSWORD", "olist_dev_local"),
    )
    conn.autocommit = True
    cur = conn.cursor()
    cur.execute("CREATE SCHEMA IF NOT EXISTS raw;")

    # Use DuckDB to read CSVs cleanly and stream via Postgres COPY
    dcon = duckdb.connect(str(DUCKDB_PATH), read_only=True)
    for table, _ in RAW_TABLES:
        cols = dcon.execute(f"DESCRIBE raw.{table}").fetchall()
        pg_type_map = {
            "BIGINT": "BIGINT",
            "INTEGER": "INTEGER",
            "DOUBLE": "DOUBLE PRECISION",
            "TIMESTAMP": "TIMESTAMP",
            "DATE": "DATE",
            "BOOLEAN": "BOOLEAN",
        }
        col_defs = ", ".join(
            f'"{name}" {pg_type_map.get(dtype.upper(), "TEXT")}'
            for name, dtype, *_ in cols
        )
        cur.execute(f"DROP TABLE IF EXISTS raw.{table} CASCADE;")
        cur.execute(f"CREATE TABLE raw.{table} ({col_defs});")

        tmp_csv = DATA_DIR / f"_{table}_pg.csv"
        dcon.execute(
            f"COPY (SELECT * FROM raw.{table}) TO '{tmp_csv.as_posix()}' (HEADER, FORMAT CSV);"
        )
        with open(tmp_csv, "r", encoding="utf-8") as fh:
            cur.copy_expert(
                f"COPY raw.{table} FROM STDIN WITH (FORMAT CSV, HEADER TRUE)", fh
            )
        tmp_csv.unlink(missing_ok=True)
        cur.execute(f"SELECT COUNT(*) FROM raw.{table};")
        cnt = cur.fetchone()[0]
        print(f"  Postgres raw.{table:<30s} -> {cnt:>10,d} rows")

    dcon.close()
    cur.close()
    conn.close()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--include-aug", action="store_true", help="Include 2018-08 orders batch")
    ap.add_argument("--postgres", action="store_true", help="Also load Postgres prod database")
    args = ap.parse_args()

    download_all()
    print(f"\nLoading DuckDB ({DUCKDB_PATH}) ...")
    load_duckdb(include_aug=args.include_aug)
    if args.postgres:
        print("\nLoading Postgres (raw schema) ...")
        load_postgres(include_aug=args.include_aug)
    print("\nDone!")


if __name__ == "__main__":
    main()
