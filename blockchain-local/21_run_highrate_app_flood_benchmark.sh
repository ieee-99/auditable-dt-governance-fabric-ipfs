set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
TS=$(date +%Y%m%d-%H%M%S)
LOG="$ROOT/../resultats/app-flood/21_run_highrate_app_flood_benchmark_${TS}.log"

mkdir -p "$ROOT/../resultats/app-flood"

test -d "$CAL"
test -f "$CAL/caliper_cmd.txt"
test -f "$CAL/networkconfig-local.yaml"
test -f "$CAL/workloads/appFloodDecisionUnique.js"
test -f "$CAL/workloads/appFloodDecisionDuplicate.js"

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

echo "ROOT=$ROOT"
echo "CAL=$CAL"
echo "CALIPER_CMD=$CALIPER_CMD"
echo "LOG=$LOG"

echo "Checking Fabric containers"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0" || true

echo "Writing high-rate Caliper benchmark"

cat > "$CAL/benchconfig-app-flood-highrate.yaml" <<'EOF2'
test:
  name: app-layer-decision-flooding-highrate
  description: High-rate local application-layer decision flooding benchmark with target send rates of 250, 500, 750, and 1000 TPS
  workers:
    number: 10
  rounds:
    - label: baseline-normal-decisions-250tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 250
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_BASE_250
          dtId: DT_BASELINE_NORMAL

    - label: unique-decision-flood-250tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 250
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_UNIQUE_250
          dtId: DT_MALICIOUS_UNIQUE

    - label: duplicate-decision-flood-250tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 250
      workload:
        module: workloads/appFloodDecisionDuplicate.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          dtId: DT_MALICIOUS_DUPLICATE
          fixedDecisionId: DT_HR_DUPLICATE_FIXED_250

    - label: post-flood-normal-decisions-250tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 250
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_POST_250
          dtId: DT_POST_FLOOD_NORMAL

    - label: baseline-normal-decisions-500tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 500
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_BASE_500
          dtId: DT_BASELINE_NORMAL

    - label: unique-decision-flood-500tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 500
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_UNIQUE_500
          dtId: DT_MALICIOUS_UNIQUE

    - label: duplicate-decision-flood-500tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 500
      workload:
        module: workloads/appFloodDecisionDuplicate.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          dtId: DT_MALICIOUS_DUPLICATE
          fixedDecisionId: DT_HR_DUPLICATE_FIXED_500

    - label: post-flood-normal-decisions-500tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 500
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_POST_500
          dtId: DT_POST_FLOOD_NORMAL

    - label: baseline-normal-decisions-750tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 750
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_BASE_750
          dtId: DT_BASELINE_NORMAL

    - label: unique-decision-flood-750tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 750
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_UNIQUE_750
          dtId: DT_MALICIOUS_UNIQUE

    - label: duplicate-decision-flood-750tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 750
      workload:
        module: workloads/appFloodDecisionDuplicate.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          dtId: DT_MALICIOUS_DUPLICATE
          fixedDecisionId: DT_HR_DUPLICATE_FIXED_750

    - label: post-flood-normal-decisions-750tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 750
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_POST_750
          dtId: DT_POST_FLOOD_NORMAL

    - label: baseline-normal-decisions-1000tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 1000
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_BASE_1000
          dtId: DT_BASELINE_NORMAL

    - label: unique-decision-flood-1000tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 1000
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_UNIQUE_1000
          dtId: DT_MALICIOUS_UNIQUE

    - label: duplicate-decision-flood-1000tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 1000
      workload:
        module: workloads/appFloodDecisionDuplicate.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          dtId: DT_MALICIOUS_DUPLICATE
          fixedDecisionId: DT_HR_DUPLICATE_FIXED_1000

    - label: post-flood-normal-decisions-1000tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: 1000
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_HR_POST_1000
          dtId: DT_POST_FLOOD_NORMAL
EOF2

cd "$CAL"

echo "Starting high-rate benchmark"
"$CALIPER_CMD" launch manager \
  --caliper-bind-sut fabric:2.2 \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-local.yaml \
  --caliper-benchconfig benchconfig-app-flood-highrate.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled | tee "$LOG"

if [ -f "$CAL/report.html" ]; then
  cp "$CAL/report.html" "$ROOT/../resultats/app-flood/report-app-flood-highrate-${TS}.html"
fi

echo "DONE"
echo "LOG=$LOG"
ls -lh "$ROOT/../resultats/app-flood/"*highrate* 2>/dev/null || true
