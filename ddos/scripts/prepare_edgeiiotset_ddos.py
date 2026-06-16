#!/usr/bin/env python3
import json
import math
from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path.home() / "exp_dt_ipfs_fabric" / "ddos"
SRC = ROOT / "DNN-EdgeIIoT-dataset.csv"
OUT_DIR = ROOT / "processed"

OUT_BIN_TRAIN = OUT_DIR / "edgeiiotset_ddos_train.csv"
OUT_BIN_TEST = OUT_DIR / "edgeiiotset_ddos_test.csv"

OUT_M4_TRAIN = OUT_DIR / "edgeiiotset_ddos4_train.csv"
OUT_M4_TEST = OUT_DIR / "edgeiiotset_ddos4_test.csv"

OUT_META = OUT_DIR / "edgeiiotset_meta.json"

CHUNK = 200000
TEST_RATIO = 0.20
SEED = 42

def ensure_dirs():
    OUT_DIR.mkdir(parents=True, exist_ok=True)

def norm_str(x):
    if pd.isna(x):
        return ""
    return str(x).strip()

def is_normal(attack_type):
    s = norm_str(attack_type).lower()
    return s == "normal" or s == "benign"

def is_ddos(attack_type):
    s = norm_str(attack_type).lower()
    if "ddos" in s:
        return True
    if s.startswith("dos"):
        return True
    if "flood" in s and ("syn" in s or "udp" in s or "http" in s or "icmp" in s or "tcp" in s):
        return True
    return False

def ddos4_class(attack_type):
    s = norm_str(attack_type).lower()
    if is_normal(s):
        return "Normal"
    if not is_ddos(s):
        return ""
    if "http" in s:
        return "DDoS_HTTP"
    if "icmp" in s:
        return "DDoS_ICMP"
    if "udp" in s:
        return "DDoS_UDP"
    if "tcp" in s or "syn" in s:
        return "DDoS_TCP"
    return "DDoS_OTHER"

def to_numeric_frame(df):
    obj_cols = df.select_dtypes(include=["object"]).columns
    for c in obj_cols:
        df[c] = pd.to_numeric(df[c], errors="coerce")
    df = df.replace([np.inf, -np.inf], np.nan)
    df = df.fillna(0.0)
    return df

def stable_split_mask(n, rng, p_test):
    return rng.random(n) < p_test

def first_pass_counts():
    attack_type_counts = {}
    total = 0
    kept_bin = 0
    kept_m4 = 0
    ignored_other = 0
    ddos_bin = 0
    normal_bin = 0

    for chunk in pd.read_csv(SRC, chunksize=CHUNK, low_memory=False):
        total += len(chunk)
        if "Attack_type" not in chunk.columns:
            raise SystemExit("Missing column Attack_type")

        at = chunk["Attack_type"].map(norm_str)
        for v, c in at.value_counts(dropna=False).to_dict().items():
            attack_type_counts[v] = attack_type_counts.get(v, 0) + int(c)

        is_n = at.map(is_normal)
        is_d = at.map(is_ddos)

        bin_mask = is_n | is_d
        kept_bin += int(bin_mask.sum())
        normal_bin += int(is_n.sum())
        ddos_bin += int(is_d.sum())
        ignored_other += int((~bin_mask).sum())

        m4 = at.map(ddos4_class)
        m4_mask = m4 != ""
        kept_m4 += int(m4_mask.sum())

    meta = {
        "source": str(SRC),
        "rows_seen": total,
        "rows_kept_binary": kept_bin,
        "rows_kept_ddos4": kept_m4,
        "rows_ignored_other_attacks": ignored_other,
        "rows_binary_ddos": ddos_bin,
        "rows_binary_normal": normal_bin,
        "attack_type_counts": attack_type_counts,
    }
    return meta

def write_outputs(meta):
    for p in [OUT_BIN_TRAIN, OUT_BIN_TEST, OUT_M4_TRAIN, OUT_M4_TEST]:
        if p.exists():
            p.unlink()

    rng = np.random.default_rng(SEED)

    target_test_bin0 = int(math.floor(meta["rows_binary_normal"] * TEST_RATIO))
    target_test_bin1 = int(math.floor(meta["rows_binary_ddos"] * TEST_RATIO))

    ddos4_targets = {}
    ddos4_seen = {}
    ddos4_test_written = {}

    for k, v in meta["attack_type_counts"].items():
        cls = ddos4_class(k)
        if cls == "":
            continue
        ddos4_seen[cls] = ddos4_seen.get(cls, 0) + int(v)

    for cls, v in ddos4_seen.items():
        ddos4_targets[cls] = int(math.floor(v * TEST_RATIO))
        ddos4_test_written[cls] = 0

    wrote_bin_train = False
    wrote_bin_test = False
    wrote_m4_train = False
    wrote_m4_test = False

    got_test_bin0 = 0
    got_test_bin1 = 0

    bin_y_counts = {"train": {0: 0, 1: 0}, "test": {0: 0, 1: 0}}
    m4_counts = {"train": {}, "test": {}}

    for chunk in pd.read_csv(SRC, chunksize=CHUNK, low_memory=False):
        at = chunk["Attack_type"].map(norm_str)

        is_n = at.map(is_normal)
        is_d = at.map(is_ddos)
        bin_mask = is_n | is_d

        if bool(bin_mask.any()):
            bin_df = chunk.loc[bin_mask].copy()
            y = np.where(is_d.loc[bin_mask].to_numpy(), 1, 0).astype(np.int8)
            bin_df["y"] = y

            drop_cols = [c for c in ["Attack_label", "Attack_type"] if c in bin_df.columns]
            if drop_cols:
                bin_df = bin_df.drop(columns=drop_cols)

            bin_df = to_numeric_frame(bin_df)

            n = len(bin_df)
            base_test = stable_split_mask(n, rng, TEST_RATIO)

            idx0 = np.where(y == 0)[0]
            idx1 = np.where(y == 1)[0]

            test_mask = np.zeros(n, dtype=bool)

            if got_test_bin0 < target_test_bin0 and len(idx0) > 0:
                cap0 = target_test_bin0 - got_test_bin0
                cand0 = idx0[base_test[idx0]]
                if len(cand0) > 0:
                    take0 = cand0[:cap0]
                    test_mask[take0] = True
                    got_test_bin0 += len(take0)

            if got_test_bin1 < target_test_bin1 and len(idx1) > 0:
                cap1 = target_test_bin1 - got_test_bin1
                cand1 = idx1[base_test[idx1]]
                if len(cand1) > 0:
                    take1 = cand1[:cap1]
                    test_mask[take1] = True
                    got_test_bin1 += len(take1)

            train_part = bin_df.loc[~test_mask]
            test_part = bin_df.loc[test_mask]

            if len(train_part) > 0:
                train_part.to_csv(OUT_BIN_TRAIN, mode="a", index=False, header=not wrote_bin_train)
                wrote_bin_train = True
                vc = train_part["y"].value_counts().to_dict()
                bin_y_counts["train"][0] += int(vc.get(0, 0))
                bin_y_counts["train"][1] += int(vc.get(1, 0))

            if len(test_part) > 0:
                test_part.to_csv(OUT_BIN_TEST, mode="a", index=False, header=not wrote_bin_test)
                wrote_bin_test = True
                vc = test_part["y"].value_counts().to_dict()
                bin_y_counts["test"][0] += int(vc.get(0, 0))
                bin_y_counts["test"][1] += int(vc.get(1, 0))

        m4 = at.map(ddos4_class)
        m4_mask = m4 != ""
        if bool(m4_mask.any()):
            m4_df = chunk.loc[m4_mask].copy()
            y4 = m4.loc[m4_mask].to_numpy()

            drop_cols = [c for c in ["Attack_label", "Attack_type"] if c in m4_df.columns]
            if drop_cols:
                m4_df = m4_df.drop(columns=drop_cols)

            m4_df["y4"] = y4
            m4_df = to_numeric_frame(m4_df)

            n = len(m4_df)
            base_test = stable_split_mask(n, rng, TEST_RATIO)

            test_mask = np.zeros(n, dtype=bool)
            uniq = np.unique(y4)

            for cls in uniq:
                target = ddos4_targets.get(cls, 0)
                already = ddos4_test_written.get(cls, 0)
                if already >= target:
                    continue
                idx = np.where(y4 == cls)[0]
                cand = idx[base_test[idx]]
                if len(cand) == 0:
                    continue
                cap = target - already
                take = cand[:cap]
                test_mask[take] = True
                ddos4_test_written[cls] = already + len(take)

            train_part = m4_df.loc[~test_mask]
            test_part = m4_df.loc[test_mask]

            if len(train_part) > 0:
                train_part.to_csv(OUT_M4_TRAIN, mode="a", index=False, header=not wrote_m4_train)
                wrote_m4_train = True
                vc = pd.Series(train_part["y4"]).value_counts().to_dict()
                for k, v in vc.items():
                    m4_counts["train"][k] = int(m4_counts["train"].get(k, 0) + int(v))

            if len(test_part) > 0:
                test_part.to_csv(OUT_M4_TEST, mode="a", index=False, header=not wrote_m4_test)
                wrote_m4_test = True
                vc = pd.Series(test_part["y4"]).value_counts().to_dict()
                for k, v in vc.items():
                    m4_counts["test"][k] = int(m4_counts["test"].get(k, 0) + int(v))

    meta["binary_split_counts"] = bin_y_counts
    meta["ddos4_split_counts"] = m4_counts
    meta["ddos4_test_target_counts"] = ddos4_targets
    meta["ddos4_test_written_counts"] = ddos4_test_written
    OUT_META.write_text(json.dumps(meta, indent=2))

    print(str(OUT_BIN_TRAIN))
    print(str(OUT_BIN_TEST))
    print(str(OUT_M4_TRAIN))
    print(str(OUT_M4_TEST))
    print(str(OUT_META))

def main():
    ensure_dirs()
    if not SRC.exists():
        raise SystemExit(f"Missing file: {SRC}")
    meta = first_pass_counts()
    write_outputs(meta)

if __name__ == "__main__":
    main()
