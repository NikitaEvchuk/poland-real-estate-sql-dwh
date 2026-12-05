"""Merge monthly Kaggle CSV snapshots into Bronze-ready CSV files with `snapshot_month`."""

import csv
import re
import sys
from pathlib import Path


def merge_snapshots(src_dir: Path, out_dir: Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    groups = {
        "bronze_sale_listings.csv": sorted(src_dir.glob("apartments_pl_*.csv")),
        "bronze_rent_listings.csv": sorted(src_dir.glob("apartments_rent_pl_*.csv")),
    }

    for out_name, files in groups.items():
        if not files:
            raise FileNotFoundError(f"No matching CSV files found for {out_name} in {src_dir}")

        headers = set()
        for f in files:
            with f.open("r", encoding="utf-8", newline="") as fp:
                headers.add(tuple(next(csv.reader(fp))))
        if len(headers) != 1:
            raise ValueError(f"Schema mismatch detected across files for {out_name}")

        base_header = list(next(iter(headers)))
        out_path = out_dir / out_name
        total_rows = 0

        with out_path.open("w", encoding="utf-8", newline="") as out_fp:
            writer = csv.writer(out_fp)
            writer.writerow(["snapshot_month"] + base_header)
            for f in files:
                match = re.search(r"(\d{4})_(\d{2})\.csv$", f.name)
                if not match:
                    raise ValueError(f"Could not extract YYYY_MM from filename: {f.name}")
                snapshot_month = f"{match.group(1)}-{match.group(2)}-01"
                with f.open("r", encoding="utf-8", newline="") as in_fp:
                    reader = csv.reader(in_fp)
                    next(reader)  # skip header
                    for row in reader:
                        writer.writerow([snapshot_month] + row)
                        total_rows += 1

        size_mb = out_path.stat().st_size / (1024 * 1024)
        print(f"Wrote {out_path} ({total_rows:,} rows, {size_mb:.2f} MB)")


if __name__ == "__main__":
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("apart_prices_PL")
    target = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("bronze_ready")
    merge_snapshots(source, target)
