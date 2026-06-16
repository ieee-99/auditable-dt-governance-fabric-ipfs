set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
CC_NAME="decision"
CC_VERSION="1.0"
CC_SEQUENCE="1"
CHANNEL="dtchannel"
ORDERER="orderer1.example.com:7050"
ORDERER_HOST="orderer1.example.com"
LOG="$ROOT/../resultats/app-flood/14b_commit_decision_all_orgs_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"

echo "Copy TLS root certs into peer0.org1 container"
docker cp "$FABRIC_DIR/crypto-config/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt" peer0.org1.example.com:/tmp/org2_peer_tls_ca.crt
docker cp "$FABRIC_DIR/crypto-config/peerOrganizations/org3.example.com/peers/peer0.org3.example.com/tls/ca.crt" peer0.org1.example.com:/tmp/org3_peer_tls_ca.crt
docker cp "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" peer0.org1.example.com:/tmp/orderer_ca.crt

echo "Check current committed status"
docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer lifecycle chaincode querycommitted \
    -C "$CHANNEL" \
    -n "$CC_NAME" || true

echo "Commit chaincode with endorsements from Org1, Org2, and Org3"
docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer lifecycle chaincode commit \
    -o "$ORDERER" \
    --ordererTLSHostnameOverride "$ORDERER_HOST" \
    --channelID "$CHANNEL" \
    --name "$CC_NAME" \
    --version "$CC_VERSION" \
    --sequence "$CC_SEQUENCE" \
    --signature-policy "OR('Org1MSP.peer','Org2MSP.peer','Org3MSP.peer')" \
    --tls \
    --cafile /tmp/orderer_ca.crt \
    --peerAddresses peer0.org1.example.com:7051 \
    --tlsRootCertFiles /etc/hyperledger/peer/tls/ca.crt \
    --peerAddresses peer0.org2.example.com:8051 \
    --tlsRootCertFiles /tmp/org2_peer_tls_ca.crt \
    --peerAddresses peer0.org3.example.com:9051 \
    --tlsRootCertFiles /tmp/org3_peer_tls_ca.crt

echo "Query committed chaincode"
docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer lifecycle chaincode querycommitted \
    -C "$CHANNEL" \
    -n "$CC_NAME"

echo "DONE"
echo "LOG=$LOG"
