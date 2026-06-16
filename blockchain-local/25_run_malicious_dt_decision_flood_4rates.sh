set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CAL="$ROOT/caliper-app-flood"
OUT="$ROOT/../resultats/app-flood"
TS=$(date +%Y%m%d-%H%M%S)
LOG="$OUT/25_malicious_dt_decision_flood_4rates_${TS}.log"

mkdir -p "$OUT"

pkill -f "caliper.*benchconfig" 2>/dev/null || true
pkill -f "node.*caliper" 2>/dev/null || true

CALIPER_CMD="$(cat "$CAL/caliper_cmd.txt")"

echo "ROOT=$ROOT"
echo "CAL=$CAL"
echo "LOG=$LOG"

echo "Checking Fabric containers"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0" || true

cat > "$CAL/connection-org1-flood-only.json" <<'JSON'
{
  "name": "dtchannel-flood-only",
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

cat > "$CAL/networkconfig-flood-only.yaml" <<'EOF2'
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
      path: connection-org1-flood-only.json
      discover: false
EOF2

cat > "$CAL/benchconfig-malicious-dt-decision-flood-4rates.yaml" <<EOF2
test:
  name: malicious-dt-decision-flood-4rates
  description: Application-layer malicious DT decision flooding at 250, 500, 750, and 1000 TPS
  workers:
    number: 5
  rounds:
    - label: malicious-dt-decision-flood-250tps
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
          assetPrefix: DT_MAL_FLOOD_250_${TS}
          dtId: DT_MALICIOUS_FLOODER

    - label: malicious-dt-decision-flood-500tps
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
          assetPrefix: DT_MAL_FLOOD_500_${TS}
          dtId: DT_MALICIOUS_FLOODER

    - label: malicious-dt-decision-flood-750tps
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
          assetPrefix: DT_MAL_FLOOD_750_${TS}
          dtId: DT_MALICIOUS_FLOODER

    - label: malicious-dt-decision-flood-1000tps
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
          assetPrefix: DT_MAL_FLOOD_1000_${TS}
          dtId: DT_MALICIOUS_FLOODER
EOF2

cd "$CAL"

"$CALIPER_CMD" launch manager \
  --caliper-bind-sut fabric:2.2 \
  --caliper-workspace "$CAL" \
  --caliper-networkconfig networkconfig-flood-only.yaml \
  --caliper-benchconfig benchconfig-malicious-dt-decision-flood-4rates.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled | tee "$LOG"

if [ -f "$CAL/report.html" ]; then
  cp "$CAL/report.html" "$OUT/report-malicious-dt-decision-flood-4rates-${TS}.html"
fi

echo "DONE"
echo "LOG=$LOG"
echo "REPORT=$OUT/report-malicious-dt-decision-flood-4rates-${TS}.html"

grep -A20 "All test results" "$LOG" || true
