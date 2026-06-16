import json
from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path.home() / "exp_dt_ipfs_fabric" / "ddos"
SRC = ROOT / "DNN-EdgeIIoT-dataset.csv"
OUT = ROOT / "processed"

def ensure_dirs():
    OUT.mkdir(parents=True, exist_ok=True)

def stable_hash_split(df, test_pct=20):
    if "frame.time" in df.columns:
        h = pd.util.hash_pandas_object(df["frame.time"].astype(str), index=False)
    else:
        h = pd.util.hash_pandas_object(pd.Series(df.index.astype(str)), index=False)
    return (h % 100) < test_pct

def normalize_series(s):
    return s.astype(str).str.strip().str.replace(r"\s+", " ", regex=True).str.lower()

def make_ddos_mask(attack_type_series):
    x = normalize_series(attack_type_series)
    is_ddos = x.str.contains("ddos", na=False) | x.str.contains("dos", na=False)
    is_normal = x.eq("normal") | x.str.contains("normal", na=False)
    y = np.where(is_ddos, 1, np.where(is_normal, 0, -1))
    return pd.Series(y, index=attack_type_series.index)

def coerce_numeric(df, ycol="y"):
    cols = [c for c in df.columns if c != ycol]
    X = df[cols].copy()
    for c in X.columns:
        if pd.api.types.is_numeric_dtype(X[c]):
            continue
        X[c] = pd.to_numeric(X[c], errors="coerce")
    X = X.replace([np.inf, -np.inf], np.nan).fillna(0.0)
    X[ycol] = df[ycol].astype(np.int8)
    return X

def append_csv(path, df, header):
    df.to_csv(path, mode="a", index=False, header=header)

def main():
    ensure_dirs()

    if not SRC.exists():
        raise SystemExit(str(SRC))

    train_path = OUT / "edgeiiotset_ddos_train.csv"
    test_path = OUT / "edgeiiotset_ddos_test.csv"
    meta_path = OUT / "edgeiiotset_ddos_meta.json"

    for p in [train_path, test_path]:
        if p.exists():
            p.unlink()

    totals = {
        "source": str(SRC),
        "rows_seen": 0,
        "rows_kept": 0,
        "rows_ddos": 0,
        "rows_normal": 0,
        "rows_ignored_other_attacks": 0,
        "features": None
    }

    wrote_train = False
    wrote_test = False

    chunksize = 200_000

    for i, chunk in enumerate(pd.read_csv(SRC, low_memory=False, chunksize=chunksize), start=1):
        totals["rows_seen"] += len(chunk)

        if "Attack_type" not in chunk.columns:
            raise SystemExit("Attack_type")

        y = make_ddos_mask(chunk["Attack_type"])
        keep = y != -1

        ignored = int((y == -1).sum())
        totals["rows_ignored_other_attacks"] += ignored

        if not keep.any():
            if i % 5 == 0:
                print("chunks=", i, "rows_seen=", totals["rows_seen"], "kept=", totals["rows_kept"])
            continue

        sub = chunk.loc[keep].copy()
        yk = y.loc[keep]
        sub["y"] = yk.values

        totals["rows_kept"] += len(sub)
        totals["rows_ddos"] += int((sub["y"] == 1).sum())
        totals["rows_normal"] += int((sub["y"] == 0).sum())

        sub = sub.drop(columns=["Attack_label", "Attack_type"], errors="ignore")
        sub = coerce_numeric(sub, ycol="y")

        if totals["features"] is None:
            totals["features"] = [c for c in sub.columns if c != "y"]

        is_test = stable_hash_split(sub, test_pct=20)
        test_df = sub.loc[is_test].copy()
        train_df = sub.loc[~is_test].copy()

        if len(train_df) > 0:
            append_csv(train_path, train_df, header=not wrote_train)
            wrote_train = True

        if len(test_df) > 0:
            append_csv(test_path, test_df, header=not wrote_test)
            wrote_test = True

        if i % 5 == 0:
            print("chunks=", i, "rows_seen=", totals["rows_seen"], "kept=", totals["rows_kept"], "ddos=", totals["rows_ddos"], "normal=", totals["rows_normal"])

    with open(meta_path, "w") as f:
        json.dump(totals, f, indent=2)

    print(str(train_path))
    print(str(test_path))
    print(str(meta_path))

if __name__ == "__main__":
    main()
