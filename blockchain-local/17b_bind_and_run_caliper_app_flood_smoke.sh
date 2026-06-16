set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
TS=$(date +%Y%m%d-%H%M%S)
BIND_LOG="$ROOT/../resultats/app-flood/17b_caliper_bind_fabric_${TS}.log"
RUN_LOG="$ROOT/../resultats/app-flood/17b_run_caliper_app_flood_smoke_${TS}.log"

mkdir -p "$ROOT/../resultats/app-flood"

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

echo "ROOT=$ROOT"
echo "CAL=$CAL"
echo "CALIPER_CMD=$CALIPER_CMD"

cd "$CAL"

echo "Caliper version"
"$CALIPER_CMD" --version || true

echo "Binding Caliper to Fabric SDK"
"$CALIPER_CMD" bind \
  --caliper-bind-sut fabric:2.2 \
  --caliper-bind-cwd "$CAL" \
  --caliper-bind-args="--legacy-peer-deps" | tee "$BIND_LOG"

echo "Checking Fabric binding packages"
npm ls fabric-network fabric-common fabric-ca-client fabric-client @hyperledger/fabric-gateway 2>/dev/null || true

echo "Running Caliper smoke test"
"$CALIPER_CMD" launch manager \
  --caliper-bind-sut fabric:2.2 \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-local.yaml \
  --caliper-benchconfig benchconfig-app-flood-smoke.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled | tee "$RUN_LOG"

if [ -f "$CAL/report.html" ]; then
  cp "$CAL/report.html" "$ROOT/../resultats/app-flood/report-app-flood-smoke-${TS}.html"
fi

echo "BIND_LOG=$BIND_LOG"
echo "RUN_LOG=$RUN_LOG"
ls -lh "$ROOT/../resultats/app-flood/"*smoke* | tail
