#!/usr/bin/env python3
"""Lesson 12: Simulate (or reset) a realistic Olist seller relocation batch in DuckDB.

Usage:
  python3 scripts/simulate_seller_relocation.py --apply   # Move 3 sellers to new cities/states
  python3 scripts/simulate_seller_relocation.py --reset   # Restore original Olist values
"""

from __future__ import annotations

import argparse
from pathlib import Path
import duckdb

DB_PATH = Path(__file__).resolve().parents[1] / "warehouse" / "olist_dev.duckdb"

RELOCATIONS = [
    # (seller_id, orig_city, orig_state, new_city, new_state)
    ("0015a82c2db000af6aaaf3ae2ecb0532", "santo andre", "SP", "campinas", "SP"),
    ("001cca7ae9ae17fb1caed9dfb1094831", "cariacica", "ES", "vitoria", "ES"),
    ("001e6ad469a905060d959994f1b41e4f", "sao goncalo", "RJ", "curitiba", "PR"),
]


def main() -> None:
    parser = argparse.ArgumentParser(description="Simulate Olist seller relocations for SCD Type 2 snapshots.")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--apply", action="store_true", help="Apply 3 simulated seller relocations")
    group.add_argument("--reset", action="store_true", help="Restore the 3 sellers to original Olist locations")
    args = parser.parse_args()

    con = duckdb.connect(str(DB_PATH))
    try:
        for sid, orig_city, orig_state, new_city, new_state in RELOCATIONS:
            city, state = (new_city, new_state) if args.apply else (orig_city, orig_state)
            con.execute(
                """
                UPDATE raw.olist_sellers_dataset
                SET seller_city = ?, seller_state = ?
                WHERE seller_id = ?
                """,
                [city, state, sid],
            )
            action = "RELOCATED" if args.apply else "RESTORED"
            print(f"[{action}] {sid[:12]}... -> {city}, {state}")
    finally:
        con.close()


if __name__ == "__main__":
    main()
