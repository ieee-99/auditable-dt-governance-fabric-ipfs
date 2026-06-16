#!/bin/bash
RESULTS_DIR=~/DT-Fabric-IPFS-2026/resultats/ipfs-bandwidth
KEY=~/.ssh/<SSH_KEY_NAME>
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
OUTPUT="$RESULTS_DIR/ipfs-storage-retrieval-${TIMESTAMP}.json"

FILE_SIZES=(1024 10240 102400 1048576 10485760)
FILE_LABELS=("1KB" "10KB" "100KB" "1MB" "10MB")

echo "=== Collecte métriques IPFS Storage/Retrieval ==="

python3 << PYEOF
import subprocess, json, time, os, random, string

key = os.path.expanduser("~/.ssh/<SSH_KEY_NAME>")
nodes = [
    {"name": "vm-ipfs-1", "ip": "<PRIVATE_IP>"},
    {"name": "vm-ipfs-2", "ip": "<PRIVATE_IP>"},
    {"name": "vm-ipfs-3", "ip": "<PRIVATE_IP>"},
    {"name": "vm-ipfs-4", "ip": "<PRIVATE_IP>"},
    {"name": "vm-ipfs-5", "ip": "<PRIVATE_IP>"},
]
file_sizes = [1024, 10240, 102400, 1048576, 10485760]
file_labels = ["1KB", "10KB", "100KB", "1MB", "10MB"]

results = {"timestamp": time.time(), "nodes": []}

for node in nodes:
    print(f"\n--- {node['name']} ({node['ip']}) ---")
    node_result = {"name": node["name"], "ip": node["ip"], "tests": []}

    for size, label in zip(file_sizes, file_labels):
        print(f"  Test {label}...")

        cmd_store = f"""ssh -i {key} <REMOTE_USER>@{node['ip']} '
            dd if=/dev/urandom bs={size} count=1 2>/dev/null | docker exec -i ipfs-daemon ipfs add -q 2>/dev/null
        '"""

        t_start = time.time()
        result = subprocess.run(cmd_store, shell=True, capture_output=True, text=True, timeout=60)
        t_store = time.time() - t_start
        cid = result.stdout.strip()

        if not cid:
            print(f"    ÉCHEC store {label}")
            continue

        cmd_retrieve = f"""ssh -i {key} <REMOTE_USER>@{node['ip']} '
            time docker exec ipfs-daemon ipfs cat {cid} > /dev/null 2>&1
        '"""

        t_start = time.time()
        subprocess.run(cmd_retrieve, shell=True, capture_output=True, text=True, timeout=60)
        t_retrieve = time.time() - t_start

        store_rate = round(size / t_store / 1024, 2)
        retrieve_rate = round(size / t_retrieve / 1024, 2)

        print(f"    Store: {t_store:.2f}s ({store_rate} KB/s) | Retrieve: {t_retrieve:.2f}s ({retrieve_rate} KB/s)")

        node_result["tests"].append({
            "file_size": label,
            "bytes": size,
            "cid": cid,
            "store_time_s": round(t_store, 3),
            "store_rate_kbs": store_rate,
            "retrieve_time_s": round(t_retrieve, 3),
            "retrieve_rate_kbs": retrieve_rate
        })

    results["nodes"].append(node_result)

output = os.path.expanduser(f"~/DT-Fabric-IPFS-2026/resultats/ipfs-bandwidth/ipfs-storage-retrieval-$(date +%Y%m%d-%H%M%S).json")
with open(output, "w") as f:
    json.dump(results, f, indent=2)
print(f"\nSauvegardé: {output}")
PYEOF
