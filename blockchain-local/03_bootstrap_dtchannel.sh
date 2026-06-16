set -euo pipefail

CHANNEL=dtchannel
ORDERER_ADDR=orderer1.example.com:7050
ORDERER_HOST=orderer1.example.com

ORDERER_CA_HOST=crypto-config/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem

ORG1_ADMIN_MSP=crypto-config/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
ORG2_ADMIN_MSP=crypto-config/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp
ORG3_ADMIN_MSP=crypto-config/peerOrganizations/org3.example.com/users/Admin@org3.example.com/msp

TX_HOST=channel-artifacts/dtchannel.tx
A1_HOST=channel-artifacts/Org1MSPanchors.tx
A2_HOST=channel-artifacts/Org2MSPanchors.tx
A3_HOST=channel-artifacts/Org3MSPanchors.tx

[ -f "$ORDERER_CA_HOST" ] || { echo "Missing $ORDERER_CA_HOST"; exit 1; }
[ -f "$TX_HOST" ] || { echo "Missing $TX_HOST"; exit 1; }
[ -f "$A1_HOST" ] || { echo "Missing $A1_HOST"; exit 1; }
[ -f "$A2_HOST" ] || { echo "Missing $A2_HOST"; exit 1; }
[ -f "$A3_HOST" ] || { echo "Missing $A3_HOST"; exit 1; }

[ -d "$ORG1_ADMIN_MSP" ] || { echo "Missing $ORG1_ADMIN_MSP"; exit 1; }
[ -d "$ORG2_ADMIN_MSP" ] || { echo "Missing $ORG2_ADMIN_MSP"; exit 1; }
[ -d "$ORG3_ADMIN_MSP" ] || { echo "Missing $ORG3_ADMIN_MSP"; exit 1; }

docker cp "$ORDERER_CA_HOST" peer0.org1.example.com:/tmp/orderer_ca.crt
docker cp "$ORDERER_CA_HOST" peer0.org2.example.com:/tmp/orderer_ca.crt
docker cp "$ORDERER_CA_HOST" peer0.org3.example.com:/tmp/orderer_ca.crt

docker cp "$TX_HOST" peer0.org1.example.com:/tmp/dtchannel.tx
docker cp "$A1_HOST" peer0.org1.example.com:/tmp/Org1MSPanchors.tx
docker cp "$A2_HOST" peer0.org2.example.com:/tmp/Org2MSPanchors.tx
docker cp "$A3_HOST" peer0.org3.example.com:/tmp/Org3MSPanchors.tx

docker exec peer0.org1.example.com sh -lc 'rm -rf /tmp/admin_msp && mkdir -p /tmp/admin_msp'
docker exec peer0.org2.example.com sh -lc 'rm -rf /tmp/admin_msp && mkdir -p /tmp/admin_msp'
docker exec peer0.org3.example.com sh -lc 'rm -rf /tmp/admin_msp && mkdir -p /tmp/admin_msp'

docker cp "$ORG1_ADMIN_MSP/." peer0.org1.example.com:/tmp/admin_msp/
docker cp "$ORG2_ADMIN_MSP/." peer0.org2.example.com:/tmp/admin_msp/
docker cp "$ORG3_ADMIN_MSP/." peer0.org3.example.com:/tmp/admin_msp/

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com \
  peer channel create \
    -o "$ORDERER_ADDR" \
    --ordererTLSHostnameOverride "$ORDERER_HOST" \
    --tls \
    --cafile /tmp/orderer_ca.crt \
    -c "$CHANNEL" \
    -f /tmp/dtchannel.tx \
    --outputBlock "/tmp/${CHANNEL}.block"

docker cp "peer0.org1.example.com:/tmp/${CHANNEL}.block" "channel-artifacts/${CHANNEL}.block"
docker cp "channel-artifacts/${CHANNEL}.block" "peer0.org2.example.com:/tmp/${CHANNEL}.block"
docker cp "channel-artifacts/${CHANNEL}.block" "peer0.org3.example.com:/tmp/${CHANNEL}.block"

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com \
  peer channel join -b "/tmp/${CHANNEL}.block"

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org2MSP \
  -e CORE_PEER_ADDRESS=peer0.org2.example.com:8051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org2.example.com \
  peer channel join -b "/tmp/${CHANNEL}.block"

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org3MSP \
  -e CORE_PEER_ADDRESS=peer0.org3.example.com:9051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org3.example.com \
  peer channel join -b "/tmp/${CHANNEL}.block"

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com \
  peer channel update \
    -o "$ORDERER_ADDR" \
    --ordererTLSHostnameOverride "$ORDERER_HOST" \
    --tls \
    --cafile /tmp/orderer_ca.crt \
    -c "$CHANNEL" \
    -f /tmp/Org1MSPanchors.tx

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org2MSP \
  -e CORE_PEER_ADDRESS=peer0.org2.example.com:8051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org2.example.com \
  peer channel update \
    -o "$ORDERER_ADDR" \
    --ordererTLSHostnameOverride "$ORDERER_HOST" \
    --tls \
    --cafile /tmp/orderer_ca.crt \
    -c "$CHANNEL" \
    -f /tmp/Org2MSPanchors.tx

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org3MSP \
  -e CORE_PEER_ADDRESS=peer0.org3.example.com:9051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org3.example.com \
  peer channel update \
    -o "$ORDERER_ADDR" \
    --ordererTLSHostnameOverride "$ORDERER_HOST" \
    --tls \
    --cafile /tmp/orderer_ca.crt \
    -c "$CHANNEL" \
    -f /tmp/Org3MSPanchors.tx

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com \
  peer channel getinfo -c "$CHANNEL"

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org2MSP \
  -e CORE_PEER_ADDRESS=peer0.org2.example.com:8051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org2.example.com \
  peer channel getinfo -c "$CHANNEL"

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org3MSP \
  -e CORE_PEER_ADDRESS=peer0.org3.example.com:9051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org3.example.com \
  peer channel getinfo -c "$CHANNEL"

echo "OK: channel ${CHANNEL} créé + join peers + anchor peers appliqués."
