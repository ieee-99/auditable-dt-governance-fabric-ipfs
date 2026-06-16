set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
TS=$(date +%Y%m%d-%H%M%S)
LOG="$ROOT/../resultats/app-flood/18_run_caliper_app_flood_local_benchmark_${TS}.log"

mkdir -p "$ROOT/../resultats/app-flood"

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

cat > "$CAL/benchconfig-app-flood-local-50tps.yaml" <<'EOF2'
test:
  name: app-layer-decision-flooding-local-50tps
  description: Complementary local application-layer decision flooding benchmark
  workers:
    number: 5
  rounds:
    - label: baseline-normal-decisions-50tps
      txNumber: 500
      rateControl:
        type: fixed-rate
        opts:
          tps: 50
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_APPF_BASELINE
          dtId: DT_BASELINE_NORMAL

    - label: unique-decision-flood-50tps
      txNumber: 1000
      rateControl:
        type: fixed-rate
        opts:
          tps: 50
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_APPF_UNIQUE_50TPS
          dtId: DT_MALICIOUS_UNIQUE

    - label: duplicate-decision-flood-50tps
      txNumber: 1000
      rateControl:
        type: fixed-rate
        opts:
          tps: 50
      workload:
        module: workloads/appFloodDecisionDuplicate.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          dtId: DT_MALICIOUS_DUPLICATE
          fixedDecisionId: DT_APPF_DUPLICATE_FIXED_50TPS

    - label: post-flood-normal-decisions-50tps
      txNumber: 500
      rateControl:
        type: fixed-rate
        opts:
          tps: 50
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_APPF_POST
          dtId: DT_POST_FLOOD_NORMAL
EOF2

cd "$CAL"

echo "CAL=$CAL"
echo "CALIPER_CMD=$CALIPER_CMD"
echo "Benchmark=benchconfig-app-flood-local-50tps.yaml"

"$CALIPER_CMD" launch manager \
  --caliper-bind-sut fabric:2.2 \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-local.yaml \
  --caliper-benchconfig benchconfig-app-flood-local-50tps.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled | tee "$LOG"

if [ -f "$CAL/report.html" ]; then
  cp "$CAL/report.html" "$ROOT/../resultats/app-flood/report-app-flood-local-50tps-${TS}.html"
fi

echo "LOG=$LOG"
ls -lh "$ROOT/../resultats/app-flood/"*50tps* "$ROOT/../resultats/app-flood/"*benchmark* 2>/dev/null || true
