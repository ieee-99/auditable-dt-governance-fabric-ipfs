set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
CC_SRC="$ROOT/chaincode/decision-contract/go"
CC_NAME="decision"
CC_LABEL="decision_1"
CC_VERSION="1.0"
CC_SEQUENCE="1"
CHANNEL="dtchannel"
ORDERER="orderer1.example.com:7050"
ORDERER_HOST="orderer1.example.com"
LOG="$ROOT/../resultats/app-flood/14_deploy_tii_decision_chaincode_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"
echo "CC_SRC=$CC_SRC"
echo "CC_NAME=$CC_NAME"

test -f "$CC_SRC/main.go"
test -f "$CC_SRC/go.mod"

grep -n "SubmitDecision" "$CC_SRC/main.go"
grep -n "decision %s already exists" "$CC_SRC/main.go"

echo "Checking vendored Go dependencies"
test -d "$CC_SRC/vendor"
test -f "$CC_SRC/go.mod"
test -f "$CC_SRC/go.sum"

echo "Packaging chaincode"
rm -f "$FABRIC_DIR/${CC_LABEL}.tar.gz"

docker run --rm \
  -v "$ROOT:/work" \
  -w /work \
  hyperledger/fabric-tools:2.5 \
  bash -lc "
    set -e
    peer lifecycle chaincode package /work/fabric-config/${CC_LABEL}.tar.gz \
      --path /work/chaincode/decision-contract/go \
      --lang golang \
      --label ${CC_LABEL}
  "

test -f "$FABRIC_DIR/${CC_LABEL}.tar.gz"
ls -lh "$FABRIC_DIR/${CC_LABEL}.tar.gz"

echo "Preparing peer containers"
for org in 1 2 3
do
  PEER="peer0.org${org}.example.com"
  docker exec "$PEER" rm -rf /tmp/admin_msp /tmp/orderer_ca.crt /tmp/${CC_LABEL}.tar.gz || true
  docker cp "$FABRIC_DIR/crypto-config/peerOrganizations/org${org}.example.com/users/Admin@org${org}.example.com/msp" "$PEER:/tmp/admin_msp"
  docker cp "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" "$PEER:/tmp/orderer_ca.crt"
  docker cp "$FABRIC_DIR/${CC_LABEL}.tar.gz" "$PEER:/tmp/${CC_LABEL}.tar.gz"
done

echo "Installing chaincode on all peers"
for org in 1 2 3
do
  PORT=$([ "$org" = "1" ] && echo 7051 || ([ "$org" = "2" ] && echo 8051 || echo 9051))
  PEER="peer0.org${org}.example.com"
  MSP="Org${org}MSP"

  echo "Installing on $PEER"

  docker exec \
    -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
    -e CORE_PEER_LOCALMSPID="$MSP" \
    -e CORE_PEER_ADDRESS="$PEER:$PORT" \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
    "$PEER" peer lifecycle chaincode install "/tmp/${CC_LABEL}.tar.gz" || true
done

echo "Getting package ID from Org1"
PKG_ID=$(docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer lifecycle chaincode queryinstalled | grep "${CC_LABEL}:" | sed -E 's/^Package ID: ([^,]+),.*/\1/' | head -1)

test -n "$PKG_ID"
echo "PKG_ID=$PKG_ID"

echo "Approving chaincode for all organizations"
for org in 1 2 3
do
  PORT=$([ "$org" = "1" ] && echo 7051 || ([ "$org" = "2" ] && echo 8051 || echo 9051))
  PEER="peer0.org${org}.example.com"
  MSP="Org${org}MSP"

  echo "Approving for $MSP"

  docker exec \
    -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
    -e CORE_PEER_LOCALMSPID="$MSP" \
    -e CORE_PEER_ADDRESS="$PEER:$PORT" \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
    "$PEER" peer lifecycle chaincode approveformyorg \
      -o "$ORDERER" \
      --ordererTLSHostnameOverride "$ORDERER_HOST" \
      --channelID "$CHANNEL" \
      --name "$CC_NAME" \
      --version "$CC_VERSION" \
      --package-id "$PKG_ID" \
      --sequence "$CC_SEQUENCE" \
      --signature-policy "OR('Org1MSP.peer','Org2MSP.peer','Org3MSP.peer')" \
      --tls \
      --cafile /tmp/orderer_ca.crt
done

echo "Checking commit readiness"
docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer lifecycle chaincode checkcommitreadiness \
    --channelID "$CHANNEL" \
    --name "$CC_NAME" \
    --version "$CC_VERSION" \
    --sequence "$CC_SEQUENCE" \
    --signature-policy "OR('Org1MSP.peer','Org2MSP.peer','Org3MSP.peer')" \
    --output json

echo "Committing chaincode"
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
    --tlsRootCertFiles /etc/hyperledger/peer/tls/ca.crt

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
