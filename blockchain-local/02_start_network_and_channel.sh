set -euo pipefail

CHANNEL=dtchannel
ORDERER=orderer1.example.com:7050
ORDERER_HOST=orderer1.example.com

docker compose up -d

sleep 2

ORDERER_CA="crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt"
test -f "$ORDERER_CA"

docker cp "$ORDERER_CA" peer0.org1.example.com:/tmp/orderer_ca.crt
docker cp "$ORDERER_CA" peer0.org2.example.com:/tmp/orderer_ca.crt
docker cp "$ORDERER_CA" peer0.org3.example.com:/tmp/orderer_ca.crt

docker cp channel-artifacts/${CHANNEL}.tx peer0.org1.example.com:/tmp/${CHANNEL}.tx
docker cp channel-artifacts/Org1MSPanchors.tx peer0.org1.example.com:/tmp/Org1MSPanchors.tx
docker cp channel-artifacts/Org2MSPanchors.tx peer0.org2.example.com:/tmp/Org2MSPanchors.tx
docker cp channel-artifacts/Org3MSPanchors.tx peer0.org3.example.com:/tmp/Org3MSPanchors.tx

docker exec peer0.org1.example.com rm -rf /tmp/admin_msp
docker exec peer0.org1.example.com mkdir -p /tmp/admin_msp
docker cp crypto-config/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp/. peer0.org1.example.com:/tmp/admin_msp/

docker exec peer0.org2.example.com rm -rf /tmp/admin_msp
docker exec peer0.org2.example.com mkdir -p /tmp/admin_msp
docker cp crypto-config/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp/. peer0.org2.example.com:/tmp/admin_msp/

docker exec peer0.org3.example.com rm -rf /tmp/admin_msp
docker exec peer0.org3.example.com mkdir -p /tmp/admin_msp
docker cp crypto-config/peerOrganizations/org3.example.com/users/Admin@org3.example.com/msp/. peer0.org3.example.com:/tmp/admin_msp/

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer channel create \
  -o ${ORDERER} --ordererTLSHostnameOverride ${ORDERER_HOST} \
  --tls --cafile /tmp/orderer_ca.crt \
  -c ${CHANNEL} -f /tmp/${CHANNEL}.tx --outputBlock /tmp/${CHANNEL}.block || true

docker exec peer0.org1.example.com sh -lc "test -f /tmp/${CHANNEL}.block" || \
docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer channel fetch 0 /tmp/${CHANNEL}.block \
  -o ${ORDERER} --ordererTLSHostnameOverride ${ORDERER_HOST} \
  --tls --cafile /tmp/orderer_ca.crt -c ${CHANNEL}

docker cp peer0.org1.example.com:/tmp/${CHANNEL}.block channel-artifacts/${CHANNEL}.block
docker cp channel-artifacts/${CHANNEL}.block peer0.org2.example.com:/tmp/${CHANNEL}.block
docker cp channel-artifacts/${CHANNEL}.block peer0.org3.example.com:/tmp/${CHANNEL}.block

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer channel join -b /tmp/${CHANNEL}.block

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org2MSP \
  -e CORE_PEER_ADDRESS=peer0.org2.example.com:8051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org2.example.com peer channel join -b /tmp/${CHANNEL}.block

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org3MSP \
  -e CORE_PEER_ADDRESS=peer0.org3.example.com:9051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org3.example.com peer channel join -b /tmp/${CHANNEL}.block

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org1MSP \
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org1.example.com peer channel update \
  -o ${ORDERER} --ordererTLSHostnameOverride ${ORDERER_HOST} \
  --tls --cafile /tmp/orderer_ca.crt \
  -c ${CHANNEL} -f /tmp/Org1MSPanchors.tx

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org2MSP \
  -e CORE_PEER_ADDRESS=peer0.org2.example.com:8051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org2.example.com peer channel update \
  -o ${ORDERER} --ordererTLSHostnameOverride ${ORDERER_HOST} \
  --tls --cafile /tmp/orderer_ca.crt \
  -c ${CHANNEL} -f /tmp/Org2MSPanchors.tx

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org3MSP \
  -e CORE_PEER_ADDRESS=peer0.org3.example.com:9051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org3.example.com peer channel update \
  -o ${ORDERER} --ordererTLSHostnameOverride ${ORDERER_HOST} \
  --tls --cafile /tmp/orderer_ca.crt \
  -c ${CHANNEL} -f /tmp/Org3MSPanchors.tx

docker exec \
  -e CORE_PEER_MSPCONFIGPATH=/tmp/admin_msp \
  -e CORE_PEER_LOCALMSPID=Org2MSP \
  -e CORE_PEER_ADDRESS=peer0.org2.example.com:8051 \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt \
  peer0.org2.example.com peer channel getinfo -c ${CHANNEL}
