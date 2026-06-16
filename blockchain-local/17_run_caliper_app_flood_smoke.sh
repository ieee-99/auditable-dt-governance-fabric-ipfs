set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
TS=$(date +%Y%m%d-%H%M%S)
LOG="$ROOT/../resultats/app-flood/17_run_caliper_app_flood_smoke_${TS}.log"

mkdir -p "$ROOT/../resultats/app-flood"

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

cd "$CAL"

echo "CAL=$CAL"
echo "CALIPER_CMD=$CALIPER_CMD"

"$CALIPER_CMD" launch manager \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-local.yaml \
  --caliper-benchconfig benchconfig-app-flood-smoke.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled | tee "$LOG"

if [ -f "$CAL/report.html" ]; then
  cp "$CAL/report.html" "$ROOT/../resultats/app-flood/report-app-flood-smoke-${TS}.html"
fi

echo "LOG=$LOG"
ls -lh "$ROOT/../resultats/app-flood/"*smoke* | tail
