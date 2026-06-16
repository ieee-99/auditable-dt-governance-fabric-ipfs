set -e
set -o pipefail

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
FABRIC_DIR="$ROOT/fabric-config"
OUT="$ROOT/../resultats/app-flood"
TS=$(date +%Y%m%d-%H%M%S)
FINAL="$OUT/final-200k-w5-same-tps-malicious-dt-flood-${TS}"
LOG="$FINAL/final_200k_w5_same_tps_malicious_dt_flood_${TS}.log"

mkdir -p "$FINAL"

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

pkill -f "caliper.*benchconfig" 2>/dev/null || true
pkill -f "node.*caliper" 2>/dev/null || true

echo "FINAL=$FINAL"
echo "LOG=$LOG"

echo "Checking Fabric containers"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|decision" | tee "$FINAL/docker_containers_before.txt"

echo "Checking crypto synchronization"
FABRIC_TLS_ORG1=$(shasum -a 256 "$FABRIC_DIR/crypto-config/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt" | awk '{print $1}')
CAL_TLS_ORG1=$(shasum -a 256 "$CAL/crypto/org1/peer0-tls-ca.crt" | awk '{print $1}')
FABRIC_TLS_ORG2=$(shasum -a 256 "$FABRIC_DIR/crypto-config/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt" | awk '{print $1}')
CAL_TLS_ORG2=$(shasum -a 256 "$CAL/crypto/org2/peer0-tls-ca.crt" | awk '{print $1}')
FABRIC_TLS_ORG3=$(shasum -a 256 "$FABRIC_DIR/crypto-config/peerOrganizations/org3.example.com/peers/peer0.org3.example.com/tls/ca.crt" | awk '{print $1}')
CAL_TLS_ORG3=$(shasum -a 256 "$CAL/crypto/org3/peer0-tls-ca.crt" | awk '{print $1}')
FABRIC_ORD=$(shasum -a 256 "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" | awk '{print $1}')
CAL_ORD=$(shasum -a 256 "$CAL/crypto/orderer/orderer1-tls-ca.crt" | awk '{print $1}')

{
echo "FABRIC_TLS_ORG1=$FABRIC_TLS_ORG1"
echo "CAL_TLS_ORG1=$CAL_TLS_ORG1"
echo "FABRIC_TLS_ORG2=$FABRIC_TLS_ORG2"
echo "CAL_TLS_ORG2=$CAL_TLS_ORG2"
echo "FABRIC_TLS_ORG3=$FABRIC_TLS_ORG3"
echo "CAL_TLS_ORG3=$CAL_TLS_ORG3"
echo "FABRIC_ORD=$FABRIC_ORD"
echo "CAL_ORD=$CAL_ORD"
} | tee "$FINAL/crypto_hash_check.txt"

if [ "$FABRIC_TLS_ORG1" != "$CAL_TLS_ORG1" ]; then echo "ERROR Org1 TLS mismatch"; exit 1; fi
if [ "$FABRIC_TLS_ORG2" != "$CAL_TLS_ORG2" ]; then echo "ERROR Org2 TLS mismatch"; exit 1; fi
if [ "$FABRIC_TLS_ORG3" != "$CAL_TLS_ORG3" ]; then echo "ERROR Org3 TLS mismatch"; exit 1; fi
if [ "$FABRIC_ORD" != "$CAL_ORD" ]; then echo "ERROR orderer TLS mismatch"; exit 1; fi

echo "Writing final W6 connection profile"

cat > "$CAL/connection-final-200k-w5-same-tps.json" <<'JSON'
{
  "name": "dtchannel-final-200k-w5-same-tps",
  "version": "1.0.0",
  "client": {
    "organization": "Org1",
    "connection": {
      "timeout": {
        "peer": { "endorser": "180000" },
        "orderer": "180000"
      }
    }
  },
  "organizations": {
    "Org1": { "mspid": "Org1MSP", "peers": ["peer0.org1.example.com"] },
    "Org2": { "mspid": "Org2MSP", "peers": ["peer0.org2.example.com"] },
    "Org3": { "mspid": "Org3MSP", "peers": ["peer0.org3.example.com"] }
  },
  "peers": {
    "peer0.org1.example.com": {
      "url": "grpcs://localhost:7051",
      "tlsCACerts": { "path": "crypto/org1/peer0-tls-ca.crt" },
      "grpcOptions": {
        "ssl-target-name-override": "peer0.org1.example.com",
        "hostnameOverride": "peer0.org1.example.com",
        "grpc.keepalive_time_ms": 120000,
        "grpc.keepalive_timeout_ms": 20000,
        "grpc.max_send_message_length": 134217728,
        "grpc.max_receive_message_length": 134217728
      }
    },
    "peer0.org2.example.com": {
      "url": "grpcs://localhost:8051",
      "tlsCACerts": { "path": "crypto/org2/peer0-tls-ca.crt" },
      "grpcOptions": {
        "ssl-target-name-override": "peer0.org2.example.com",
        "hostnameOverride": "peer0.org2.example.com",
        "grpc.keepalive_time_ms": 120000,
        "grpc.keepalive_timeout_ms": 20000,
        "grpc.max_send_message_length": 134217728,
        "grpc.max_receive_message_length": 134217728
      }
    },
    "peer0.org3.example.com": {
      "url": "grpcs://localhost:9051",
      "tlsCACerts": { "path": "crypto/org3/peer0-tls-ca.crt" },
      "grpcOptions": {
        "ssl-target-name-override": "peer0.org3.example.com",
        "hostnameOverride": "peer0.org3.example.com",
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
      "tlsCACerts": { "path": "crypto/orderer/orderer1-tls-ca.crt" },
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
      "orderers": ["orderer1.example.com"],
      "peers": {
        "peer0.org1.example.com": {
          "endorsingPeer": true,
          "chaincodeQuery": true,
          "ledgerQuery": true,
          "eventSource": true
        },
        "peer0.org2.example.com": {
          "endorsingPeer": true,
          "chaincodeQuery": true,
          "ledgerQuery": true,
          "eventSource": true
        },
        "peer0.org3.example.com": {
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

cat > "$CAL/networkconfig-final-200k-w5-same-tps.yaml" <<'EOF2'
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
      path: connection-final-200k-w5-same-tps.json
      discover: false
EOF2

cat > "$CAL/benchconfig-final-200k-w5-same-tps-malicious-dt-flood.yaml" <<EOF2
test:
  name: final-200k-w5-same-tps-malicious-dt-decision-flood
  description: Final single Caliper benchmark for malicious DT decision flooding with 200000 transactions, 5 workers, and the same target TPS as the main Fabric benchmark
  workers:
    number: 5
  rounds:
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
          assetPrefix: DT_FINAL_200K_W5_SAMETPS_MAL_FLOOD_500_${TS}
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
          assetPrefix: DT_FINAL_200K_W5_SAMETPS_MAL_FLOOD_1000_${TS}
          dtId: DT_MALICIOUS_FLOODER

    - label: malicious-dt-decision-flood-2000tps
      txNumber: 50000
      rateControl:
        type: fixed-rate
        opts:
          tps: 2000
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_FINAL_200K_W5_SAMETPS_MAL_FLOOD_2000_${TS}
          dtId: DT_MALICIOUS_FLOODER

    - label: malicious-dt-decision-flood-3000tps
      txNumber: 50000
      rateControl:
        type: fixed-rate
        opts:
          tps: 3000
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_FINAL_200K_W5_SAMETPS_MAL_FLOOD_3000_${TS}
          dtId: DT_MALICIOUS_FLOODER
EOF2

cp "$CAL/networkconfig-final-200k-w5-same-tps.yaml" "$FINAL/"
cp "$CAL/connection-final-200k-w5-same-tps.json" "$FINAL/"
cp "$CAL/benchconfig-final-200k-w5-same-tps-malicious-dt-flood.yaml" "$FINAL/"
cp "$CAL/workloads/appFloodDecisionUnique.js" "$FINAL/"

cd "$CAL"

MAX_SECONDS=2700

set +e
"$CALIPER_CMD" launch manager \
  --caliper-bind-sut fabric:2.2 \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-final-200k-w5-same-tps.yaml \
  --caliper-benchconfig benchconfig-final-200k-w5-same-tps-malicious-dt-flood.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled > "$LOG" 2>&1 &
CALIPER_PID=$!

(
  sleep "$MAX_SECONDS"
  if kill -0 "$CALIPER_PID" 2>/dev/null; then
    echo "ERROR: benchmark exceeded ${MAX_SECONDS}s and was stopped. This run is invalid." | tee -a "$LOG"
    kill "$CALIPER_PID" 2>/dev/null
  fi
) &
WATCHDOG_PID=$!

tail -f "$LOG" | grep -E "Transaction Info|Test result|All test results|Benchmark finished|Benchmark successfully|Generated report|ERROR|Failed|No valid responses" &
TAIL_PID=$!

wait "$CALIPER_PID"
RC=$?

kill "$WATCHDOG_PID" 2>/dev/null
kill "$TAIL_PID" 2>/dev/null

set -e

if grep -q "benchmark exceeded" "$LOG"; then
  exit 124
fi

if [ "$RC" -ne 0 ]; then
  echo "ERROR: Caliper exited with code $RC"
  exit "$RC"
fi

if [ -f "$CAL/report.html" ]; then
  cp "$CAL/report.html" "$FINAL/report-final-200k-w5-same-tps-malicious-dt-decision-flood-${TS}.html"
  cp "$CAL/report.html" "$OUT/report-final-200k-w5-same-tps-malicious-dt-decision-flood-${TS}.html"
fi

docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|decision" | tee "$FINAL/docker_containers_after.txt"

echo "DONE"
echo "FINAL=$FINAL"
echo "LOG=$LOG"
echo "HTML=$FINAL/report-final-200k-w5-same-tps-malicious-dt-decision-flood-${TS}.html"

grep -A30 "All test results" "$LOG" | tee "$FINAL/final_table_extract.txt" || true
