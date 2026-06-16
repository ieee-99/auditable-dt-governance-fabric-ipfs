set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
LOG="$ROOT/../resultats/app-flood/12_create_join_verify_dtchannel_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

CHANNEL="dtchannel"
ORDERER="orderer1.example.com:7050"
ORDERER_HOST="orderer1.example.com"

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"

echo "Checking required files"
test -f "$FABRIC_DIR/dtchannel.tx"
test -f "$FABRIC_DIR/Org1MSPanchors.tx"
test -f "$FABRIC_DIR/Org2MSPanchors.tx"
test -f "$FABRIC_DIR/Org3MSPanchors.tx"
test -f "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt"

echo "Copying channel artifacts and MSP into peer containers"
for org in 1 2 3
do
  PEER="peer0.org${org}.example.com"
  MSP="Org${org}MSP"
  docker exec "$PEER" rm -rf /tmp/admin_msp /tmp/orderer_ca.crt /tmp/dtchannel.tx /tmp/dtchannel.block /tmp/${MSP}anchors.tx || true
  docker cp "$FABRIC_DIR/crypto-config/peerOrganizations/org${org}.example.com/users/Admin@org${org}.example.com/msp" "$PEER:/tmp/admin_msp"
  docker cp "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" "$PEER:/tmp/orderer_ca.crt"
  docker cp "$FABRIC_DIR/dtchannel.tx" "$PEER:/tmp/dtchannel.tx"
  docker cp "$FABRIC_DIR/${MSP}anchors.tx" "$PEER:/tmp/${MSP}anchors.tx"
done

echo "Creating channel from Org1"
docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer channel create \
  -o "$ORDERER" \
  --ordererTLSHostnameOverride "$ORDERER_HOST" \
  -c "$CHANNEL" \
  -f /tmp/dtchannel.tx \
  --outputBlock /tmp/dtchannel.block \
  --tls \
  --cafile /tmp/orderer_ca.crt

echo "Exporting channel block from Org1"
docker cp peer0.org1.example.com:/tmp/dtchannel.block "$FABRIC_DIR/dtchannel.block"

echo "Joining all peers"
for org in 1 2 3
do
  PEER="peer0.org${org}.example.com"
  docker cp "$FABRIC_DIR/dtchannel.block" "$PEER:/tmp/dtchannel.block"

  docker exec \
    -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
    -e CORE_PEER_LOCALMSPID=Org${org}MSP \
    -e CORE_PEER_ADDRESS=peer0.org${org}.example.com:$([ "$org" = "1" ] && echo 7051 || ([ "$org" = "2" ] && echo 8051 || echo 9051)) \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
    "$PEER" peer channel join -b /tmp/dtchannel.block || true
done

echo "Updating anchor peers"
for org in 1 2 3
do
  PORT=$([ "$org" = "1" ] && echo 7051 || ([ "$org" = "2" ] && echo 8051 || echo 9051))
  PEER="peer0.org${org}.example.com"
  MSP="Org${org}MSP"

  docker exec \
    -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
    -e CORE_PEER_LOCALMSPID="$MSP" \
    -e CORE_PEER_ADDRESS="$PEER:$PORT" \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
    "$PEER" peer channel update \
    -o "$ORDERER" \
    --ordererTLSHostnameOverride "$ORDERER_HOST" \
    --tls \
    --cafile /tmp/orderer_ca.crt \
    -c "$CHANNEL" \
    -f "/tmp/${MSP}anchors.tx" || true
done

echo "Verifying channel info from each peer"
for org in 1 2 3
do
  PORT=$([ "$org" = "1" ] && echo 7051 || ([ "$org" = "2" ] && echo 8051 || echo 9051))
  PEER="peer0.org${org}.example.com"

  echo "===== $PEER ====="
  docker exec \
    -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
    -e CORE_PEER_LOCALMSPID=Org${org}MSP \
    -e CORE_PEER_ADDRESS="$PEER:$PORT" \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
    "$PEER" peer channel getinfo -c "$CHANNEL"
done

echo "DONE"
echo "LOG=$LOG"
