#!/usr/bin/env bash
set -euo pipefail

FABRIC_TAG="${FABRIC_TAG:-2.5}"
CHANNEL_NAME="${CHANNEL_NAME:-dtchannel}"
SYS_CHANNEL="${SYS_CHANNEL:-system-channel}"

ROOT="$HOME/exp_dt_ipfs_fabric"
CFG="$ROOT/fabric-config"
ART="$CFG/channel-artifacts"

# 1 = nettoyage complet (containers + volumes) / 0 = conserver données
CLEAN="${CLEAN:-1}"

COMPOSE_BIN="docker compose"
command -v docker-compose >/dev/null 2>&1 && COMPOSE_BIN="docker-compose"

echo "=========================================="
echo "DEPLOIEMENT HYPERLEDGER FABRIC (3 orderers, 3 orgs) - ETCDRAFT/TLS"
echo "ROOT=$ROOT"
echo "CFG =$CFG"
echo "TAG =$FABRIC_TAG"
echo "=========================================="

mkdir -p "$CFG" "$ART"

# network
if ! docker network inspect net_fabric >/dev/null 2>&1; then
  docker network create net_fabric >/dev/null
fi

echo "🧹 Nettoyage (CLEAN=$CLEAN)..."
if [[ "$CLEAN" == "1" ]]; then
  # stop compose if exists
  if [[ -f "$CFG/docker-compose.yaml" ]]; then
    $COMPOSE_BIN -f "$CFG/docker-compose.yaml" down -v --remove-orphans 2>/dev/null || true
  fi

  docker rm -f \
    orderer1.example.com orderer2.example.com orderer3.example.com \
    peer0.org1.example.com peer0.org2.example.com peer0.org3.example.com \
    2>/dev/null || true

  docker volume rm \
    exp_orderer1-data exp_orderer2-data exp_orderer3-data \
    exp_peer0-org1-data exp_peer0-org2-data exp_peer0-org3-data \
    2>/dev/null || true
fi

# (re)create volumes
for v in exp_orderer1-data exp_orderer2-data exp_orderer3-data exp_peer0-org1-data exp_peer0-org2-data exp_peer0-org3-data; do
  docker volume inspect "$v" >/dev/null 2>&1 || docker volume create "$v" >/dev/null
done

# reset workspace (safe)
rm -rf "$CFG/crypto-config" "$CFG/crypto-config.yaml" "$CFG/configtx.yaml" "$CFG/docker-compose.yaml" 2>/dev/null || true
rm -rf "$ART"/* 2>/dev/null || true
mkdir -p "$ART"

cd "$CFG"

echo "📦 Pull images Fabric..."
docker pull "hyperledger/fabric-orderer:$FABRIC_TAG" >/dev/null
docker pull "hyperledger/fabric-peer:$FABRIC_TAG" >/dev/null
docker pull "hyperledger/fabric-tools:$FABRIC_TAG" >/dev/null

echo "🗂️  crypto-config.yaml..."
cat > crypto-config.yaml <<'YAML'
OrdererOrgs:
  - Name: Orderer
    Domain: example.com
    EnableNodeOUs: true
    Specs:
      - Hostname: orderer1
      - Hostname: orderer2
      - Hostname: orderer3

PeerOrgs:
  - Name: Org1
    Domain: org1.example.com
    EnableNodeOUs: true
    Template: { Count: 1 }
    Users: { Count: 1 }

  - Name: Org2
    Domain: org2.example.com
    EnableNodeOUs: true
    Template: { Count: 1 }
    Users: { Count: 1 }

  - Name: Org3
    Domain: org3.example.com
    EnableNodeOUs: true
    Template: { Count: 1 }
    Users: { Count: 1 }
YAML

echo "🔐 cryptogen generate..."
docker run --rm -v "$(pwd)":/work -w /work "hyperledger/fabric-tools:$FABRIC_TAG" \
  cryptogen generate --config=/work/crypto-config.yaml --output=/work/crypto-config

echo "📄 configtx.yaml..."
cat > configtx.yaml <<'YAML'
Organizations:
  - &OrdererOrg
    Name: OrdererOrg
    ID: OrdererMSP
    MSPDir: crypto-config/ordererOrganizations/example.com/msp
    Policies:
      Readers: { Type: Signature, Rule: "OR('OrdererMSP.member')" }
      Writers: { Type: Signature, Rule: "OR('OrdererMSP.member')" }
      Admins:  { Type: Signature, Rule: "OR('OrdererMSP.admin')" }

  - &Org1
    Name: Org1MSP
    ID: Org1MSP
    MSPDir: crypto-config/peerOrganizations/org1.example.com/msp
    Policies:
      Readers:     { Type: Signature, Rule: "OR('Org1MSP.admin','Org1MSP.peer','Org1MSP.client')" }
      Writers:     { Type: Signature, Rule: "OR('Org1MSP.admin','Org1MSP.client')" }
      Admins:      { Type: Signature, Rule: "OR('Org1MSP.admin')" }
      Endorsement: { Type: Signature, Rule: "OR('Org1MSP.peer')" }
    AnchorPeers:
      - Host: peer0.org1.example.com
        Port: 7051

  - &Org2
    Name: Org2MSP
    ID: Org2MSP
    MSPDir: crypto-config/peerOrganizations/org2.example.com/msp
    Policies:
      Readers:     { Type: Signature, Rule: "OR('Org2MSP.admin','Org2MSP.peer','Org2MSP.client')" }
      Writers:     { Type: Signature, Rule: "OR('Org2MSP.admin','Org2MSP.client')" }
      Admins:      { Type: Signature, Rule: "OR('Org2MSP.admin')" }
      Endorsement: { Type: Signature, Rule: "OR('Org2MSP.peer')" }
    AnchorPeers:
      - Host: peer0.org2.example.com
        Port: 8051

  - &Org3
    Name: Org3MSP
    ID: Org3MSP
    MSPDir: crypto-config/peerOrganizations/org3.example.com/msp
    Policies:
      Readers:     { Type: Signature, Rule: "OR('Org3MSP.admin','Org3MSP.peer','Org3MSP.client')" }
      Writers:     { Type: Signature, Rule: "OR('Org3MSP.admin','Org3MSP.client')" }
      Admins:      { Type: Signature, Rule: "OR('Org3MSP.admin')" }
      Endorsement: { Type: Signature, Rule: "OR('Org3MSP.peer')" }
    AnchorPeers:
      - Host: peer0.org3.example.com
        Port: 9051

Capabilities:
  Channel: &ChannelCapabilities { V2_0: true }
  Orderer: &OrdererCapabilities { V2_0: true }
  Application: &ApplicationCapabilities { V2_0: true }

Application: &ApplicationDefaults
  Organizations:
  Policies:
    Readers:              { Type: ImplicitMeta, Rule: "ANY Readers" }
    Writers:              { Type: ImplicitMeta, Rule: "ANY Writers" }
    Admins:               { Type: ImplicitMeta, Rule: "MAJORITY Admins" }
    LifecycleEndorsement: { Type: ImplicitMeta, Rule: "MAJORITY Endorsement" }
    Endorsement:          { Type: ImplicitMeta, Rule: "MAJORITY Endorsement" }
  Capabilities: { <<: *ApplicationCapabilities }

Orderer: &OrdererDefaults
  OrdererType: etcdraft
  Addresses:
    - orderer1.example.com:7050
    - orderer2.example.com:8050
    - orderer3.example.com:9050
  EtcdRaft:
    Consenters:
      - Host: orderer1.example.com
        Port: 7050
        ClientTLSCert: crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/server.crt
        ServerTLSCert: crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/server.crt
      - Host: orderer2.example.com
        Port: 8050
        ClientTLSCert: crypto-config/ordererOrganizations/example.com/orderers/orderer2.example.com/tls/server.crt
        ServerTLSCert: crypto-config/ordererOrganizations/example.com/orderers/orderer2.example.com/tls/server.crt
      - Host: orderer3.example.com
        Port: 9050
        ClientTLSCert: crypto-config/ordererOrganizations/example.com/orderers/orderer3.example.com/tls/server.crt
        ServerTLSCert: crypto-config/ordererOrganizations/example.com/orderers/orderer3.example.com/tls/server.crt
  BatchTimeout: 2s
  BatchSize:
    MaxMessageCount: 50
    AbsoluteMaxBytes: 99 MB
    PreferredMaxBytes: 512 KB
  Organizations:
  Policies:
    Readers:         { Type: ImplicitMeta, Rule: "ANY Readers" }
    Writers:         { Type: ImplicitMeta, Rule: "ANY Writers" }
    Admins:          { Type: ImplicitMeta, Rule: "MAJORITY Admins" }
    BlockValidation: { Type: ImplicitMeta, Rule: "ANY Writers" }
  Capabilities: { <<: *OrdererCapabilities }

Channel: &ChannelDefaults
  Policies:
    Readers: { Type: ImplicitMeta, Rule: "ANY Readers" }
    Writers: { Type: ImplicitMeta, Rule: "ANY Writers" }
    Admins:  { Type: ImplicitMeta, Rule: "MAJORITY Admins" }
  Capabilities: { <<: *ChannelCapabilities }

Profiles:
  ThreeOrgsOrdererGenesis:
    <<: *ChannelDefaults
    Orderer:
      <<: *OrdererDefaults
      Organizations: [ *OrdererOrg ]
    Consortiums:
      SampleConsortium:
        Organizations: [ *Org1, *Org2, *Org3 ]

  ThreeOrgsChannel:
    Consortium: SampleConsortium
    <<: *ChannelDefaults
    Application:
      <<: *ApplicationDefaults
      Organizations: [ *Org1, *Org2, *Org3 ]
YAML

echo "🏗️  Génération genesis.block + channel tx + anchors..."
docker run --rm -v "$(pwd)":/work -w /work -e FABRIC_CFG_PATH=/work "hyperledger/fabric-tools:$FABRIC_TAG" \
  configtxgen -profile ThreeOrgsOrdererGenesis -channelID "$SYS_CHANNEL" -outputBlock /work/channel-artifacts/genesis.block

docker run --rm -v "$(pwd)":/work -w /work -e FABRIC_CFG_PATH=/work "hyperledger/fabric-tools:$FABRIC_TAG" \
  configtxgen -profile ThreeOrgsChannel -channelID "$CHANNEL_NAME" -outputCreateChannelTx /work/channel-artifacts/${CHANNEL_NAME}.tx

for ORG in Org1MSP Org2MSP Org3MSP; do
  docker run --rm -v "$(pwd)":/work -w /work -e FABRIC_CFG_PATH=/work "hyperledger/fabric-tools:$FABRIC_TAG" \
    configtxgen -profile ThreeOrgsChannel -channelID "$CHANNEL_NAME" \
    -outputAnchorPeersUpdate "/work/channel-artifacts/${ORG}anchors.tx" -asOrg "$ORG"
done

echo "🐳 docker-compose.yaml (FIX: aucun ORDERER_GENERAL_CLUSTER_* => pas de panic)"
cat > docker-compose.yaml <<EOF
networks:
  net_fabric:
    external: true

volumes:
  orderer1data:  { external: true, name: exp_orderer1-data }
  orderer2data:  { external: true, name: exp_orderer2-data }
  orderer3data:  { external: true, name: exp_orderer3-data }
  peer0org1data: { external: true, name: exp_peer0-org1-data }
  peer0org2data: { external: true, name: exp_peer0-org2-data }
  peer0org3data: { external: true, name: exp_peer0-org3-data }

services:
  orderer1.example.com:
    container_name: orderer1.example.com
    image: hyperledger/fabric-orderer:$FABRIC_TAG
    environment:
      - FABRIC_LOGGING_SPEC=INFO
      - ORDERER_GENERAL_LISTENADDRESS=0.0.0.0
      - ORDERER_GENERAL_LISTENPORT=7050
      - ORDERER_GENERAL_LOCALMSPID=OrdererMSP
      - ORDERER_GENERAL_LOCALMSPDIR=/var/hyperledger/orderer/msp
      - ORDERER_GENERAL_BOOTSTRAPMETHOD=file
      - ORDERER_GENERAL_BOOTSTRAPFILE=/var/hyperledger/orderer/genesis.block
      - ORDERER_GENERAL_TLS_ENABLED=true
      - ORDERER_GENERAL_TLS_PRIVATEKEY=/var/hyperledger/orderer/tls/server.key
      - ORDERER_GENERAL_TLS_CERTIFICATE=/var/hyperledger/orderer/tls/server.crt
      - ORDERER_GENERAL_TLS_ROOTCAS=[/var/hyperledger/orderer/tls/ca.crt]
      - ORDERER_FILELEDGER_LOCATION=/var/hyperledger/production/orderer
    volumes:
      - orderer1data:/var/hyperledger/production/orderer
      - ./crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/msp:/var/hyperledger/orderer/msp
      - ./crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls:/var/hyperledger/orderer/tls
      - ./channel-artifacts/genesis.block:/var/hyperledger/orderer/genesis.block
    ports: ["7050:7050"]
    networks: ["net_fabric"]

  orderer2.example.com:
    container_name: orderer2.example.com
    image: hyperledger/fabric-orderer:$FABRIC_TAG
    environment:
      - FABRIC_LOGGING_SPEC=INFO
      - ORDERER_GENERAL_LISTENADDRESS=0.0.0.0
      - ORDERER_GENERAL_LISTENPORT=8050
      - ORDERER_GENERAL_LOCALMSPID=OrdererMSP
      - ORDERER_GENERAL_LOCALMSPDIR=/var/hyperledger/orderer/msp
      - ORDERER_GENERAL_BOOTSTRAPMETHOD=file
      - ORDERER_GENERAL_BOOTSTRAPFILE=/var/hyperledger/orderer/genesis.block
      - ORDERER_GENERAL_TLS_ENABLED=true
      - ORDERER_GENERAL_TLS_PRIVATEKEY=/var/hyperledger/orderer/tls/server.key
      - ORDERER_GENERAL_TLS_CERTIFICATE=/var/hyperledger/orderer/tls/server.crt
      - ORDERER_GENERAL_TLS_ROOTCAS=[/var/hyperledger/orderer/tls/ca.crt]
      - ORDERER_FILELEDGER_LOCATION=/var/hyperledger/production/orderer
    volumes:
      - orderer2data:/var/hyperledger/production/orderer
      - ./crypto-config/ordererOrganizations/example.com/orderers/orderer2.example.com/msp:/var/hyperledger/orderer/msp
      - ./crypto-config/ordererOrganizations/example.com/orderers/orderer2.example.com/tls:/var/hyperledger/orderer/tls
      - ./channel-artifacts/genesis.block:/var/hyperledger/orderer/genesis.block
    ports: ["8050:8050"]
    networks: ["net_fabric"]

  orderer3.example.com:
    container_name: orderer3.example.com
    image: hyperledger/fabric-orderer:$FABRIC_TAG
    environment:
      - FABRIC_LOGGING_SPEC=INFO
      - ORDERER_GENERAL_LISTENADDRESS=0.0.0.0
      - ORDERER_GENERAL_LISTENPORT=9050
      - ORDERER_GENERAL_LOCALMSPID=OrdererMSP
      - ORDERER_GENERAL_LOCALMSPDIR=/var/hyperledger/orderer/msp
      - ORDERER_GENERAL_BOOTSTRAPMETHOD=file
      - ORDERER_GENERAL_BOOTSTRAPFILE=/var/hyperledger/orderer/genesis.block
      - ORDERER_GENERAL_TLS_ENABLED=true
      - ORDERER_GENERAL_TLS_PRIVATEKEY=/var/hyperledger/orderer/tls/server.key
      - ORDERER_GENERAL_TLS_CERTIFICATE=/var/hyperledger/orderer/tls/server.crt
      - ORDERER_GENERAL_TLS_ROOTCAS=[/var/hyperledger/orderer/tls/ca.crt]
      - ORDERER_FILELEDGER_LOCATION=/var/hyperledger/production/orderer
    volumes:
      - orderer3data:/var/hyperledger/production/orderer
      - ./crypto-config/ordererOrganizations/example.com/orderers/orderer3.example.com/msp:/var/hyperledger/orderer/msp
      - ./crypto-config/ordererOrganizations/example.com/orderers/orderer3.example.com/tls:/var/hyperledger/orderer/tls
      - ./channel-artifacts/genesis.block:/var/hyperledger/orderer/genesis.block
    ports: ["9050:9050"]
    networks: ["net_fabric"]

  peer0.org1.example.com:
    container_name: peer0.org1.example.com
    image: hyperledger/fabric-peer:$FABRIC_TAG
    environment:
      - FABRIC_LOGGING_SPEC=INFO
      - CORE_VM_ENDPOINT=unix:///host/var/run/docker.sock
      - CORE_VM_DOCKER_HOSTCONFIG_NETWORKMODE=net_fabric
      - CORE_PEER_ID=peer0.org1.example.com
      - CORE_PEER_ADDRESS=peer0.org1.example.com:7051
      - CORE_PEER_LISTENADDRESS=0.0.0.0:7051
      - CORE_PEER_GOSSIP_EXTERNALENDPOINT=peer0.org1.example.com:7051
      - CORE_PEER_GOSSIP_BOOTSTRAP=peer0.org1.example.com:7051
      - CORE_PEER_LOCALMSPID=Org1MSP
      - CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/peer/msp
      - CORE_PEER_TLS_ENABLED=true
      - CORE_PEER_TLS_CERT_FILE=/etc/hyperledger/peer/tls/server.crt
      - CORE_PEER_TLS_KEY_FILE=/etc/hyperledger/peer/tls/server.key
      - CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt
      - CORE_OPERATIONS_LISTENADDRESS=0.0.0.0:9443
    volumes:
      - /var/run/docker.sock:/host/var/run/docker.sock
      - peer0org1data:/var/hyperledger/production
      - ./crypto-config/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/msp:/etc/hyperledger/peer/msp
      - ./crypto-config/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls:/etc/hyperledger/peer/tls
    command: peer node start
    ports: ["7051:7051","9443:9443"]
    networks: ["net_fabric"]

  peer0.org2.example.com:
    container_name: peer0.org2.example.com
    image: hyperledger/fabric-peer:$FABRIC_TAG
    environment:
      - FABRIC_LOGGING_SPEC=INFO
      - CORE_VM_ENDPOINT=unix:///host/var/run/docker.sock
      - CORE_VM_DOCKER_HOSTCONFIG_NETWORKMODE=net_fabric
      - CORE_PEER_ID=peer0.org2.example.com
      - CORE_PEER_ADDRESS=peer0.org2.example.com:8051
      - CORE_PEER_LISTENADDRESS=0.0.0.0:8051
      - CORE_PEER_GOSSIP_EXTERNALENDPOINT=peer0.org2.example.com:8051
      - CORE_PEER_GOSSIP_BOOTSTRAP=peer0.org2.example.com:8051
      - CORE_PEER_LOCALMSPID=Org2MSP
      - CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/peer/msp
      - CORE_PEER_TLS_ENABLED=true
      - CORE_PEER_TLS_CERT_FILE=/etc/hyperledger/peer/tls/server.crt
      - CORE_PEER_TLS_KEY_FILE=/etc/hyperledger/peer/tls/server.key
      - CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt
      - CORE_OPERATIONS_LISTENADDRESS=0.0.0.0:9444
    volumes:
      - /var/run/docker.sock:/host/var/run/docker.sock
      - peer0org2data:/var/hyperledger/production
      - ./crypto-config/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/msp:/etc/hyperledger/peer/msp
      - ./crypto-config/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls:/etc/hyperledger/peer/tls
    command: peer node start
    ports: ["8051:8051","9444:9444"]
    networks: ["net_fabric"]

  peer0.org3.example.com:
    container_name: peer0.org3.example.com
    image: hyperledger/fabric-peer:$FABRIC_TAG
    environment:
      - FABRIC_LOGGING_SPEC=INFO
      - CORE_VM_ENDPOINT=unix:///host/var/run/docker.sock
      - CORE_VM_DOCKER_HOSTCONFIG_NETWORKMODE=net_fabric
      - CORE_PEER_ID=peer0.org3.example.com
      - CORE_PEER_ADDRESS=peer0.org3.example.com:9051
      - CORE_PEER_LISTENADDRESS=0.0.0.0:9051
      - CORE_PEER_GOSSIP_EXTERNALENDPOINT=peer0.org3.example.com:9051
      - CORE_PEER_GOSSIP_BOOTSTRAP=peer0.org3.example.com:9051
      - CORE_PEER_LOCALMSPID=Org3MSP
      - CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/peer/msp
      - CORE_PEER_TLS_ENABLED=true
      - CORE_PEER_TLS_CERT_FILE=/etc/hyperledger/peer/tls/server.crt
      - CORE_PEER_TLS_KEY_FILE=/etc/hyperledger/peer/tls/server.key
      - CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/peer/tls/ca.crt
      - CORE_OPERATIONS_LISTENADDRESS=0.0.0.0:9445
    volumes:
      - /var/run/docker.sock:/host/var/run/docker.sock
      - peer0org3data:/var/hyperledger/production
      - ./crypto-config/peerOrganizations/org3.example.com/peers/peer0.org3.example.com/msp:/etc/hyperledger/peer/msp
      - ./crypto-config/peerOrganizations/org3.example.com/peers/peer0.org3.example.com/tls:/etc/hyperledger/peer/tls
    command: peer node start
    ports: ["9051:9051","9445:9445"]
    networks: ["net_fabric"]
EOF

echo "🚀 Up..."
$COMPOSE_BIN -f docker-compose.yaml up -d
sleep 5

echo "🔍 Conteneurs:"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Networks}}' | egrep 'orderer|peer' || true

echo "🧪 Sanity DNS (dans net_fabric):"
docker run --rm --network net_fabric alpine:3.20 sh -lc \
'getent hosts orderer1.example.com; getent hosts orderer2.example.com; getent hosts orderer3.example.com' || true

# Channel create/join intégré (optionnel mais utile)
echo "⛓️  Create/Join channel: $CHANNEL_NAME"
ORDERER_CA="/work/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt"

peer_org1() {
  docker run --rm --network net_fabric \
    -v "$(pwd)":/work -w /work \
    -e CORE_PEER_LOCALMSPID=Org1MSP \
    -e CORE_PEER_MSPCONFIGPATH=/work/crypto-config/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp \
    -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051 \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/work/crypto-config/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt \
    "hyperledger/fabric-tools:$FABRIC_TAG" peer "$@"
}
peer_org2() {
  docker run --rm --network net_fabric \
    -v "$(pwd)":/work -w /work \
    -e CORE_PEER_LOCALMSPID=Org2MSP \
    -e CORE_PEER_MSPCONFIGPATH=/work/crypto-config/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp \
    -e CORE_PEER_ADDRESS=peer0.org2.example.com:8051 \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/work/crypto-config/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt \
    "hyperledger/fabric-tools:$FABRIC_TAG" peer "$@"
}
peer_org3() {
  docker run --rm --network net_fabric \
    -v "$(pwd)":/work -w /work \
    -e CORE_PEER_LOCALMSPID=Org3MSP \
    -e CORE_PEER_MSPCONFIGPATH=/work/crypto-config/peerOrganizations/org3.example.com/users/Admin@org3.example.com/msp \
    -e CORE_PEER_ADDRESS=peer0.org3.example.com:9051 \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/work/crypto-config/peerOrganizations/org3.example.com/peers/peer0.org3.example.com/tls/ca.crt \
    "hyperledger/fabric-tools:$FABRIC_TAG" peer "$@"
}

# create channel (Org1 admin)
peer_org1 channel create \
  -o orderer1.example.com:7050 \
  -c "$CHANNEL_NAME" \
  -f "/work/channel-artifacts/${CHANNEL_NAME}.tx" \
  --outputBlock "/work/channel-artifacts/${CHANNEL_NAME}.block" \
  --tls --cafile "$ORDERER_CA"

# join peers
peer_org1 channel join -b "/work/channel-artifacts/${CHANNEL_NAME}.block"
peer_org2 channel join -b "/work/channel-artifacts/${CHANNEL_NAME}.block"
peer_org3 channel join -b "/work/channel-artifacts/${CHANNEL_NAME}.block"

# anchor updates
peer_org1 channel update -o orderer1.example.com:7050 -c "$CHANNEL_NAME" -f "/work/channel-artifacts/Org1MSPanchors.tx" --tls --cafile "$ORDERER_CA"
peer_org2 channel update -o orderer1.example.com:7050 -c "$CHANNEL_NAME" -f "/work/channel-artifacts/Org2MSPanchors.tx" --tls --cafile "$ORDERER_CA"
peer_org3 channel update -o orderer1.example.com:7050 -c "$CHANNEL_NAME" -f "/work/channel-artifacts/Org3MSPanchors.tx" --tls --cafile "$ORDERER_CA"

echo "✅ OK: channel créé + peers join + anchors."
echo "✅ Artefacts: $ART"
echo "✅ Compose  : $CFG/docker-compose.yaml"

