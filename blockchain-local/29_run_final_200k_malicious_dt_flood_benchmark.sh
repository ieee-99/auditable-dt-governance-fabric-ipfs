set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
FABRIC_DIR="$ROOT/fabric-config"
OUT="$ROOT/../resultats/app-flood"
TS=$(date +%Y%m%d-%H%M%S)
FINAL="$OUT/final-200k-malicious-dt-flood-${TS}"
LOG="$FINAL/final_200k_malicious_dt_decision_flood_${TS}.log"

mkdir -p "$FINAL"

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

echo "ROOT=$ROOT"
echo "CAL=$CAL"
echo "FINAL=$FINAL"
echo "LOG=$LOG"

echo "Stopping old Caliper processes"
pkill -f "caliper.*benchconfig" 2>/dev/null || true
pkill -f "node.*caliper" 2>/dev/null || true

echo "Checking Fabric containers"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|decision" | tee "$FINAL/docker_containers_before.txt"

echo "Checking required ports"
lsof -iTCP -sTCP:LISTEN -n -P | grep -E "7050|7051" | tee "$FINAL/ports_before.txt"

echo "Checking crypto synchronization"
FABRIC_TLS=$(shasum -a 256 "$FABRIC_DIR/crypto-config/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt" | awk '{print $1}')
CALIPER_TLS=$(shasum -a 256 "$CAL/crypto/org1/peer0-tls-ca.crt" | awk '{print $1}')
FABRIC_ORD=$(shasum -a 256 "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" | awk '{print $1}')
CALIPER_ORD=$(shasum -a 256 "$CAL/crypto/orderer/orderer1-tls-ca.crt" | awk '{print $1}')
FABRIC_ADMIN=$(shasum -a 256 "$FABRIC_DIR/crypto-config/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp/signcerts/"* | awk '{print $1}' | head -1)
CALIPER_ADMIN=$(shasum -a 256 "$CAL/crypto/org1/admin-cert.pem" | awk '{print $1}')

{
echo "FABRIC_TLS=$FABRIC_TLS"
echo "CALIPER_TLS=$CALIPER_TLS"
echo "FABRIC_ORD=$FABRIC_ORD"
echo "CALIPER_ORD=$CALIPER_ORD"
echo "FABRIC_ADMIN=$FABRIC_ADMIN"
echo "CALIPER_ADMIN=$CALIPER_ADMIN"
} | tee "$FINAL/crypto_hash_check.txt"

if [ "$FABRIC_TLS" != "$CALIPER_TLS" ]; then
  echo "ERROR: Org1 peer TLS mismatch. Run 26_sync_caliper_crypto_from_current_fabric.sh first."
  exit 1
fi

if [ "$FABRIC_ORD" != "$CALIPER_ORD" ]; then
  echo "ERROR: Orderer TLS mismatch. Run 26_sync_caliper_crypto_from_current_fabric.sh first."
  exit 1
fi

if [ "$FABRIC_ADMIN" != "$CALIPER_ADMIN" ]; then
  echo "ERROR: Admin certificate mismatch. Run 26_sync_caliper_crypto_from_current_fabric.sh first."
  exit 1
fi

echo "Checking high-rate Fabric batching configuration"
grep -nE "BatchTimeout|MaxMessageCount|AbsoluteMaxBytes|PreferredMaxBytes" "$FABRIC_DIR/configtx.yaml" | tee "$FINAL/fabric_batching_config.txt"

echo "Writing final Caliper network configuration"

cat > "$CAL/connection-org1-final-200k.json" <<'JSON'
{
  "name": "dtchannel-final-200k",
  "version": "1.0.0",
  "client": {
    "organization": "Org1",
    "connection": {
      "timeout": {
        "peer": {
          "endorser": "120000"
        },
        "orderer": "120000"
      }
    }
  },
  "organizations": {
    "Org1": {
      "mspid": "Org1MSP",
      "peers": [
        "peer0.org1.example.com"
      ]
    }
  },
  "peers": {
    "peer0.org1.example.com": {
      "url": "grpcs://localhost:7051",
      "tlsCACerts": {
        "path": "crypto/org1/peer0-tls-ca.crt"
      },
      "grpcOptions": {
        "ssl-target-name-override": "peer0.org1.example.com",
        "hostnameOverride": "peer0.org1.example.com",
        "grpc.keepalive_time_ms": 120000,
        "grpc.keepalive_timeout_ms": 20000,
        "grpc.max_send_message_length": 134217728,
        "grpc.max_receive_message_length": 134217728
      }
    }
  },
  "orderers": {
    "orderer1.example.com": {
      "url": "grpcs://localhost:7050",
      "tlsCACerts": {
        "path": "crypto/orderer/orderer1-tls-ca.crt"
      },
      "grpcOptions": {
        "ssl-target-name-override": "orderer1.example.com",
        "hostnameOverride": "orderer1.example.com",
        "grpc.keepalive_time_ms": 120000,
        "grpc.keepalive_timeout_ms": 20000,
        "grpc.max_send_message_length": 134217728,
        "grpc.max_receive_message_length": 134217728
      }
    }
  },
  "channels": {
    "dtchannel": {
      "orderers": [
        "orderer1.example.com"
      ],
      "peers": {
        "peer0.org1.example.com": {
          "endorsingPeer": true,
          "chaincodeQuery": true,
          "ledgerQuery": true,
          "eventSource": true
        }
      }
    }
  }
}
JSON

cat > "$CAL/networkconfig-final-200k.yaml" <<'EOF2'
name: Fabric
version: "2.0.0"

caliper:
  blockchain: fabric

channels:
  - channelName: dtchannel
    contracts:
      - id: decision

organizations:
  - mspid: Org1MSP
    identities:
      certificates:
        - name: AdminOrg1A
          clientPrivateKey:
            path: crypto/org1/admin-key.pem
          clientSignedCert:
            path: crypto/org1/admin-cert.pem
    connectionProfile:
      path: connection-org1-final-200k.json
      discover: false
EOF2

echo "Writing final 200k benchmark configuration"

cat > "$CAL/benchconfig-final-200k-malicious-dt-flood.yaml" <<EOF2
test:
  name: final-200k-malicious-dt-decision-flood
  description: Final single Caliper benchmark for malicious DT decision flooding with 200000 total transactions
  workers:
    number: 4
  rounds:
    - label: malicious-dt-decision-flood-250tps
      txNumber: 50000
      rateControl:
        type: fixed-rate
        opts:
          tps: 250
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_FINAL_200K_MAL_FLOOD_250_${TS}
          dtId: DT_MALICIOUS_FLOODER

    - label: malicious-dt-decision-flood-500tps
      txNumber: 50000
      rateControl:
        type: fixed-rate
        opts:
          tps: 500
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_FINAL_200K_MAL_FLOOD_500_${TS}
          dtId: DT_MALICIOUS_FLOODER

    - label: malicious-dt-decision-flood-750tps
      txNumber: 50000
      rateControl:
        type: fixed-rate
        opts:
          tps: 750
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_FINAL_200K_MAL_FLOOD_750_${TS}
          dtId: DT_MALICIOUS_FLOODER

    - label: malicious-dt-decision-flood-1000tps
      txNumber: 50000
      rateControl:
        type: fixed-rate
        opts:
          tps: 1000
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_FINAL_200K_MAL_FLOOD_1000_${TS}
          dtId: DT_MALICIOUS_FLOODER
EOF2

cp "$CAL/networkconfig-final-200k.yaml" "$FINAL/"
cp "$CAL/connection-org1-final-200k.json" "$FINAL/"
cp "$CAL/benchconfig-final-200k-malicious-dt-flood.yaml" "$FINAL/"
cp "$CAL/workloads/appFloodDecisionUnique.js" "$FINAL/"

echo "Starting final 200k benchmark"
cd "$CAL"

"$CALIPER_CMD" launch manager \
  --caliper-bind-sut fabric:2.2 \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-final-200k.yaml \
  --caliper-benchconfig benchconfig-final-200k-malicious-dt-flood.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled | tee "$LOG"

if [ -f "$CAL/report.html" ]; then
  cp "$CAL/report.html" "$FINAL/report-final-200k-malicious-dt-decision-flood-${TS}.html"
  cp "$CAL/report.html" "$OUT/report-final-200k-malicious-dt-decision-flood-${TS}.html"
fi

echo "Checking Fabric containers after benchmark"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|decision" | tee "$FINAL/docker_containers_after.txt"

echo "DONE"
echo "FINAL=$FINAL"
echo "LOG=$LOG"
echo "HTML=$FINAL/report-final-200k-malicious-dt-decision-flood-${TS}.html"

grep -A30 "All test results" "$LOG" | tee "$FINAL/final_table_extract.txt" || true
