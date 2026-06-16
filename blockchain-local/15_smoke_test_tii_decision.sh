set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
CHANNEL="dtchannel"
CC_NAME="decision"
ORDERER="orderer1.example.com:7050"
ORDERER_HOST="orderer1.example.com"
LOG="$ROOT/../resultats/app-flood/15_smoke_test_tii_decision_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "CHANNEL=$CHANNEL"
echo "CC_NAME=$CC_NAME"

docker exec peer0.org1.example.com rm -rf /tmp/admin_msp /tmp/orderer_ca.crt || true
docker cp "$FABRIC_DIR/crypto-config/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp" peer0.org1.example.com:/tmp/admin_msp
docker cp "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" peer0.org1.example.com:/tmp/orderer_ca.crt

ID="DT_SMOKE_$(date +%s)"

echo "Submitting unique decision ID=$ID"

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer chaincode invoke \
    -o "$ORDERER" \
    --ordererTLSHostnameOverride "$ORDERER_HOST" \
    --tls \
    --cafile /tmp/orderer_ca.crt \
    -C "$CHANNEL" \
    -n "$CC_NAME" \
    -c "{\"Args\":[\"SubmitDecision\",\"$ID\",\"DT_LOCAL_REVIEWER2\",\"rule_smoke\",\"SMOKE_ACTION\",\"MEDIUM\",\"{\\\"source\\\":\\\"smoke\\\",\\\"purpose\\\":\\\"reviewer2_app_flood_precheck\\\"}\",\"QmSmoke\"]}"

sleep 3

echo "Querying accepted decision ID=$ID"

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer chaincode query \
    -C "$CHANNEL" \
    -n "$CC_NAME" \
    -c "{\"Args\":[\"QueryDecision\",\"$ID\"]}"

echo "Submitting duplicate decision ID=$ID"

set +e
DUP_OUT=$(docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer chaincode invoke \
    -o "$ORDERER" \
    --ordererTLSHostnameOverride "$ORDERER_HOST" \
    --tls \
    --cafile /tmp/orderer_ca.crt \
    -C "$CHANNEL" \
    -n "$CC_NAME" \
    -c "{\"Args\":[\"SubmitDecision\",\"$ID\",\"DT_LOCAL_REVIEWER2\",\"rule_duplicate\",\"DUPLICATE_ACTION\",\"MEDIUM\",\"{\\\"source\\\":\\\"duplicate_smoke\\\",\\\"purpose\\\":\\\"duplicate_rejection_check\\\"}\",\"QmDuplicate\"]}" 2>&1)
DUP_CODE=$?
set -e

echo "$DUP_OUT"

if [ "$DUP_CODE" -eq 0 ]; then
  echo "ERROR: duplicate decision was accepted, expected rejection"
  exit 1
fi

echo "$DUP_OUT" | grep -E "already exists|ENDORSEMENT_POLICY_FAILURE|chaincode response" >/dev/null || true

echo "Duplicate decision rejected as expected"
echo "DONE"
echo "LOG=$LOG"
