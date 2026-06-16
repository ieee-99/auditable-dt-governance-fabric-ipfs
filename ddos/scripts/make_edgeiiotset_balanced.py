from pathlib import Path
import pandas as pd

ROOT = Path.home() / "exp_dt_ipfs_fabric" / "ddos" / "processed"
SRC = ROOT / "edgeiiotset_ddos_train.csv"
OUT = ROOT / "edgeiiotset_ddos_train_balanced.csv"

def main():
    if OUT.exists():
        OUT.unlink()

    target_per_class = 300000
    got0 = 0
    got1 = 0
    wrote = False

    for chunk in pd.read_csv(SRC, chunksize=200000):
        c0 = chunk[chunk["y"] == 0]
        c1 = chunk[chunk["y"] == 1]

        need0 = max(0, target_per_class - got0)
        need1 = max(0, target_per_class - got1)

        if need0 > 0 and len(c0) > 0:
            take0 = c0.head(need0)
        else:
            take0 = c0.iloc[0:0]

        if need1 > 0 and len(c1) > 0:
            take1 = c1.head(need1)
        else:
            take1 = c1.iloc[0:0]

        out = pd.concat([take0, take1], ignore_index=True)

        if len(out) > 0:
            out.to_csv(OUT, mode="a", index=False, header=not wrote)
            wrote = True

        got0 += len(take0)
        got1 += len(take1)

        if got0 >= target_per_class and got1 >= target_per_class:
            break

    print(str(OUT))
    print("y0=", got0, "y1=", got1)

if __name__ == "__main__":
    main()
