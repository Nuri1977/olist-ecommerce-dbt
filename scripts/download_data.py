"""Download the real Olist Brazilian E-Commerce CSVs and load DuckDB (dev) + optional Databricks Free Edition (prod).

Usage:
  python3 scripts/download_data.py                 # download CSVs + load dev DuckDB (2016-09..2018-07)
  python3 scripts/download_data.py --include-aug   # also load held-back 2018-08 batch (Lesson 16 incremental)
  python3 scripts/download_data.py --databricks    # also load Databricks Free Edition Unity Catalog (uses DATABRICKS_* env vars)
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
    """Download all 8 Olist raw CSVs plus the Portuguese->English category translation seed."""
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
    """Load all 8 raw Olist tables into local DuckDB (warehouse/olist_dev.duckdb).

    By default, holds back August 2018 orders so Lesson 16 can demonstrate a real
    incremental load batch with dbt's is_incremental() macro.
    """
    DUCKDB_PATH.parent.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(DUCKDB_PATH))
    con.execute("CREATE SCHEMA IF NOT EXISTS raw;")
    total_rows = 0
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
        total_rows += cnt
        print(f"  DuckDB raw.{table:<32s} -> {cnt:>10,d} rows")
    print(f"  {'TOTAL (8 raw tables)':<39s} -> {total_rows:>10,d} rows")
    con.close()


def load_databricks(include_aug: bool = False, batch_size: int = 5000) -> None:
    """Load all 8 raw Olist tables into Databricks Free Edition Unity Catalog (raw schema).

    Reads credentials exclusively from environment variables (never hardcoded):
      DATABRICKS_HOST, DATABRICKS_HTTP_PATH, DATABRICKS_TOKEN, DATABRICKS_CATALOG
    """
    from databricks import sql as dbsql

    host = os.environ["DATABRICKS_HOST"]
    http_path = os.environ["DATABRICKS_HTTP_PATH"]
    token = os.environ["DATABRICKS_TOKEN"]
    catalog = os.environ.get("DATABRICKS_CATALOG", "workspace")

    dcon = duckdb.connect(str(DUCKDB_PATH), read_only=True)
    type_map = {
        "BIGINT": "BIGINT",
        "INTEGER": "INT",
        "DOUBLE": "DOUBLE",
        "TIMESTAMP": "TIMESTAMP",
        "DATE": "DATE",
        "BOOLEAN": "BOOLEAN",
    }

    with dbsql.connect(server_hostname=host, http_path=http_path, access_token=token) as conn:
        with conn.cursor() as cur:
            cur.execute(f"CREATE SCHEMA IF NOT EXISTS `{catalog}`.raw")
            for table, _ in RAW_TABLES:
                cols = dcon.execute(f"DESCRIBE raw.{table}").fetchall()
                col_defs = ", ".join(
                    f"`{name}` {type_map.get(dtype.upper(), 'STRING')}"
                    for name, dtype, *_ in cols
                )
                fqn = f"`{catalog}`.raw.`{table}`"
                cur.execute(f"DROP TABLE IF EXISTS {fqn}")
                cur.execute(f"CREATE TABLE {fqn} ({col_defs}) USING DELTA")

                rows = dcon.execute(f"SELECT * FROM raw.{table}").fetchall()
                placeholders = ", ".join(["%s"] * len(cols))
                insert_sql = f"INSERT INTO {fqn} VALUES ({placeholders})"
                for i in range(0, len(rows), batch_size):
                    cur.executemany(insert_sql, rows[i : i + batch_size])
                print(f"  Databricks {fqn:<42s} -> {len(rows):>10,d} rows")

    dcon.close()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--include-aug",
        action="store_true",
        help="Include held-back 2018-08 orders batch (used in Lesson 16 incremental models)",
    )
    ap.add_argument(
        "--databricks",
        action="store_true",
        help="Also load Databricks Free Edition Unity Catalog (uses DATABRICKS_* env vars)",
    )
    args = ap.parse_args()

    download_all()
    print(f"\nLoading DuckDB ({DUCKDB_PATH}) ...")
    load_duckdb(include_aug=args.include_aug)
    if args.databricks:
        print("\nLoading Databricks Free Edition (raw schema) ...")
        load_databricks(include_aug=args.include_aug)
    print("\nDone!")


if __name__ == "__main__":
    main()
