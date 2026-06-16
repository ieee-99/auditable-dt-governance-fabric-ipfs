set -euo pipefail

CHANNEL=dtchannel

run_peer() {
  P="$1"
  MSPID="$2"
  ADDR="$3"
  echo "== ${P} (${MSPID}) =="

  docker exec \
    -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
    -e CORE_PEER_LOCALMSPID="$MSPID" \
    -e CORE_PEER_ADDRESS="$ADDR" \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
    "$P" peer channel list

  docker exec \
    -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
    -e CORE_PEER_LOCALMSPID="$MSPID" \
    -e CORE_PEER_ADDRESS="$ADDR" \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
    "$P" peer channel getinfo -c "$CHANNEL"
}

run_peer peer0.org1.example.com Org1MSP peer0.org1.example.com:7051
run_peer peer0.org2.example.com Org2MSP peer0.org2.example.com:8051
run_peer peer0.org3.example.com Org3MSP peer0.org3.example.com:9051

echo "OK: vérification terminée."
