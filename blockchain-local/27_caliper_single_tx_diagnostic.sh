set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
OUT="$ROOT/../resultats/app-flood"
TS=$(date +%Y%m%d-%H%M%S)
LOG="$OUT/27_caliper_single_tx_diagnostic_${TS}.log"

mkdir -p "$OUT"

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

cat > "$CAL/benchconfig-single-tx-diagnostic.yaml" <<EOF2
test:
  name: single-tx-diagnostic
  description: One transaction diagnostic after syncing Caliper crypto
  workers:
    number: 1
  rounds:
    - label: single-submitdecision
      txNumber: 1
      rateControl:
        type: fixed-rate
        opts:
          tps: 1
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_SINGLE_DIAG_${TS}
          dtId: DT_CALIPER_DIAGNOSTIC
EOF2

cd "$CAL"

"$CALIPER_CMD" launch manager \
  --caliper-bind-sut fabric:2.2 \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-flood-only.yaml \
  --caliper-benchconfig benchconfig-single-tx-diagnostic.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled | tee "$LOG"

echo "LOG=$LOG"
