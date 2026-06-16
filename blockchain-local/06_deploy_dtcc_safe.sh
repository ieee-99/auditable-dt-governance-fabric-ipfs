set -euo pipefail

CHANNEL="dtchannel"
CC_NAME="dtcc"
PEER="peer0.org1.example.com"
MSP="Org1MSP"
ADDR="peer0.org1.example.com:7051"

out="$(docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID="$MSP" \
  -e CORE_PEER_ADDRESS="$ADDR" \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  "$PEER" peer lifecycle chaincode querycommitted -C "$CHANNEL" -n "$CC_NAME" 2>/dev/null || true)"

if printf "%s" "$out" | grep -qE "Version:[[:space:]]*1\.0, Sequence:[[:space:]]*1"; then
  echo "OK: $CC_NAME deja committed sur $CHANNEL (Version 1.0, Sequence 1). Rien a faire."
  exit 0
fi

bash 06_deploy_dtcc_v2.sh
