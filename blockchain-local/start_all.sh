#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

echo "🚀 START ALL (Digital Twins Stack)"
echo "ROOT=$ROOT"

./stop_all.sh || true
sleep 2
./scripts/run_all_tmux.sh
