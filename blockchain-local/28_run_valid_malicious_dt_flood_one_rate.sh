set -e

RATE="${1:-}"
if [ -z "$RATE" ]; then
  echo "Usage: bash 28_run_valid_malicious_dt_flood_one_rate.sh 250|500|750|1000"
  exit 1
fi

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
FABRIC_DIR="$ROOT/fabric-config"
OUT="$ROOT/../resultats/app-flood"
TS=$(date +%Y%m%d-%H%M%S)
LOG="$OUT/28_valid_malicious_dt_flood_${RATE}tps_${TS}.log"

mkdir -p "$OUT"

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

echo "RATE=$RATE"
echo "ROOT=$ROOT"
echo "CAL=$CAL"
echo "LOG=$LOG"

echo "Stopping old Caliper processes"
pkill -f "caliper.*benchconfig" 2>/dev/null || true
pkill -f "node.*caliper" 2>/dev/null || true

echo "Checking Fabric containers"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0" || true

echo "Checking required ports"
lsof -iTCP -sTCP:LISTEN -n -P | grep -E "7050|7051" || true

echo "Checking crypto synchronization"
FABRIC_TLS=$(shasum -a 256 "$FABRIC_DIR/crypto-config/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt" | awk '{print $1}')
CALIPER_TLS=$(shasum -a 256 "$CAL/crypto/org1/peer0-tls-ca.crt" | awk '{print $1}')
FABRIC_ORD=$(shasum -a 256 "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" | awk '{print $1}')
CALIPER_ORD=$(shasum -a 256 "$CAL/crypto/orderer/orderer1-tls-ca.crt" | awk '{print $1}')

echo "FABRIC_TLS=$FABRIC_TLS"
echo "CALIPER_TLS=$CALIPER_TLS"
echo "FABRIC_ORD=$FABRIC_ORD"
echo "CALIPER_ORD=$CALIPER_ORD"

if [ "$FABRIC_TLS" != "$CALIPER_TLS" ]; then
  echo "ERROR: Org1 peer TLS mismatch. Run 26_sync_caliper_crypto_from_current_fabric.sh first."
  exit 1
fi

if [ "$FABRIC_ORD" != "$CALIPER_ORD" ]; then
  echo "ERROR: Orderer TLS mismatch. Run 26_sync_caliper_crypto_from_current_fabric.sh first."
  exit 1
fi

cat > "$CAL/benchconfig-valid-malicious-dt-flood-${RATE}tps.yaml" <<EOF2
test:
  name: valid-malicious-dt-flood-${RATE}tps
  description: Valid application-layer malicious DT decision flooding at ${RATE} TPS
  workers:
    number: 4
  rounds:
    - label: malicious-dt-decision-flood-${RATE}tps
      txNumber: 10000
      rateControl:
        type: fixed-rate
        opts:
          tps: ${RATE}
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_VALID_MAL_FLOOD_${RATE}_${TS}
          dtId: DT_MALICIOUS_FLOODER
EOF2

cd "$CAL"

"$CALIPER_CMD" launch manager \
  --caliper-bind-sut fabric:2.2 \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-flood-only.yaml \
  --caliper-benchconfig "benchconfig-valid-malicious-dt-flood-${RATE}tps.yaml" \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled | tee "$LOG"

if [ -f "$CAL/report.html" ]; then
  cp "$CAL/report.html" "$OUT/report-valid-malicious-dt-flood-${RATE}tps-${TS}.html"
fi

echo "DONE"
echo "LOG=$LOG"
echo "REPORT=$OUT/report-valid-malicious-dt-flood-${RATE}tps-${TS}.html"
