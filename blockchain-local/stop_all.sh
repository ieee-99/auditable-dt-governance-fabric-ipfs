#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

echo "🛑 STOP ALL (Digital Twins Stack)"

# stop tmux session dtstack only
tmux kill-session -t dtstack 2>/dev/null || true

# stop AAS + IPFS
"$ROOT/scripts/infra_down.sh" || true

# stop Fabric (no reset)
"$ROOT/scripts/fabric_down.sh" || true

echo "✅ STOP done"
