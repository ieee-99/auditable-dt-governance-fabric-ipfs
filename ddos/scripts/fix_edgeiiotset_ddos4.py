#!/usr/bin/env python3
import json
from pathlib import Path
import numpy as np
import pandas as pd

ROOT = Path.home() / "exp_dt_ipfs_fabric" / "ddos"
SRC = ROOT / "DNN-EdgeIIoT-dataset.csv"
OUT_DIR = ROOT / "processed"
OUT_TRAIN = OUT_DIR / "edgeiiotset_ddos4_train.csv"
OUT_TEST  = OUT_DIR / "edgeiiotset_ddos4_test.csv"
OUT_META  = OUT_DIR / "edgeiiotset_ddos4_meta.json"

CHUNK = 200000
TEST_RATIO = 0.20
SEED = 42

def norm_str(x):
    if pd.isna(x):
        return ""
    return str(x).strip()

def is_normal(s):
    s = norm_str(s).lower()
    return s == "normal" or s == "benign"

def is_ddos(s):
    s = norm_str(s).lower()
    if "ddos" in s:
        return True
    if s.startswith("dos"):
        return True
    if "flood" in s and ("syn" in s or "udp" in s or "http" in s or "icmp" in s or "tcp" in s):
        return True
    return False

def ddos4_class(s):
    s0 = norm_str(s).lower()
    if is_normal(s0):
        return "Normal"
    if not is_ddos(s0):
        return ""
    if "http" in s0:
        return "DDoS_HTTP"
    if "icmp" in s0:
        return "DDoS_ICMP"
    if "udp" in s0:
        return "DDoS_UDP"
    if "tcp" in s0 or "syn" in s0:
        return "DDoS_TCP"
    return "DDoS_OTHER"

def to_numeric_features(df, drop_cols):
    if drop_cols:
        df = df.drop(columns=[c for c in drop_cols if c in df.columns])
    for c in df.columns:
        if df[c].dtype == "object":
            df[c] = pd.to_numeric(df[c], errors="coerce")
    df = df.replace([np.inf, -np.inf], np.nan).fillna(0.0)
    return df

def main():
    if not SRC.exists():
        raise SystemExit(f"Missing file: {SRC}")

    if OUT_TRAIN.exists(): OUT_TRAIN.unlink()
    if OUT_TEST.exists():  OUT_TEST.unlink()

    rng = np.random.default_rng(SEED)

    wrote_train = False
    wrote_test = False
    rows_seen = 0
    kept = 0
    train_counts = {}
    test_counts = {}

    for chunk in pd.read_csv(SRC, chunksize=CHUNK, low_memory=False):
        rows_seen += len(chunk)

        if "Attack_type" not in chunk.columns:
            raise SystemExit("Missing column Attack_type")

        at = chunk["Attack_type"].map(norm_str)
        y4 = at.map(ddos4_class)

        mask = y4 != ""
        if not bool(mask.any()):
            continue

        kept += int(mask.sum())

        feat = chunk.loc[mask].copy()
        y4v = y4.loc[mask].astype(str).to_numpy()

        feat = to_numeric_features(feat, drop_cols=["Attack_label", "Attack_type"])
        feat["y4"] = y4v

        n = len(feat)
        test_mask = rng.random(n) < TEST_RATIO

        tr = feat.loc[~test_mask]
        te = feat.loc[test_mask]

        if len(tr) > 0:
            tr.to_csv(OUT_TRAIN, mode="a", index=False, header=not wrote_train)
            wrote_train = True
            vc = pd.Series(tr["y4"]).value_counts().to_dict()
            for k, v in vc.items():
                train_counts[k] = int(train_counts.get(k, 0) + int(v))

        if len(te) > 0:
            te.to_csv(OUT_TEST, mode="a", index=False, header=not wrote_test)
            wrote_test = True
            vc = pd.Series(te["y4"]).value_counts().to_dict()
            for k, v in vc.items():
                test_counts[k] = int(test_counts.get(k, 0) + int(v))

    meta = {
        "source": str(SRC),
        "rows_seen": rows_seen,
        "rows_kept": kept,
        "train_counts": train_counts,
        "test_counts": test_counts
    }
    OUT_META.write_text(json.dumps(meta, indent=2))

    print(str(OUT_TRAIN))
    print(str(OUT_TEST))
    print(str(OUT_META))
    print("train_counts:", train_counts)
    print("test_counts:", test_counts)

if __name__ == "__main__":
    main()
