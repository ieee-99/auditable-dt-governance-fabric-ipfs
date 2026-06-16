set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
LOG="$ROOT/../resultats/app-flood/09_verify_channel_chaincode_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"

echo "Container status"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|dtcc" || true

echo "Preparing admin MSP and orderer CA inside peer0.org1"
docker exec peer0.org1.example.com rm -rf /tmp/admin_msp /tmp/orderer_ca.crt || true
docker cp "$FABRIC_DIR/crypto-config/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp" peer0.org1.example.com:/tmp/admin_msp
docker cp "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" peer0.org1.example.com:/tmp/orderer_ca.crt

echo "Channel info from Org1 peer"
docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer channel getinfo -c dtchannel

echo "Committed chaincodes on dtchannel"
docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer lifecycle chaincode querycommitted -C dtchannel

echo "DONE"
echo "LOG=$LOG"
