set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
LOG="$ROOT/../resultats/app-flood/20_rebuild_highrate_fabric_network_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"

echo "Removing old Fabric containers"
NAMES=$(docker ps -a --format '{{.Names}}' | grep -E '^(orderer[123]\.example\.com|peer0\.org[123]\.example\.com|dev-peer0\.org[123]\.example\.com)' || true)
if [ -n "$NAMES" ]; then
  echo "$NAMES" | xargs docker rm -f
fi

echo "Removing old Fabric volumes"
VOLUMES=$(docker volume ls -q | grep -E '^(exp_orderer|exp_peer0|peer0org|orderer[123]-data|dev-peer0|dtcc)' || true)
if [ -n "$VOLUMES" ]; then
  echo "$VOLUMES" | xargs docker volume rm -f || true
fi

echo "Cleaning generated artifacts"
rm -rf "$FABRIC_DIR/crypto-config"
rm -rf "$FABRIC_DIR/channel-artifacts"
rm -f "$FABRIC_DIR/genesis.block"
rm -f "$FABRIC_DIR/dtchannel.tx"
rm -f "$FABRIC_DIR/"*anchors.tx
mkdir -p "$FABRIC_DIR/channel-artifacts"

cd "$FABRIC_DIR"

echo "Confirm high-rate batching parameters"
grep -nE "BatchTimeout|MaxMessageCount|AbsoluteMaxBytes|PreferredMaxBytes" configtx.yaml

PROFILES="$(python3 - <<'PY'
import re
profiles=[]
inside=False
with open("configtx.yaml","r",encoding="utf-8") as f:
    for line in f:
        if re.match(r'^Profiles:\s*$', line):
            inside=True
            continue
        if inside:
            if re.match(r'^[^\s]', line):
                break
            m=re.match(r'^\s{2}([A-Za-z0-9._-]+):\s*$', line)
            if m:
                profiles.append(m.group(1))
print("\n".join(profiles))
PY
)"

GENESIS_PROFILE="$(echo "$PROFILES" | grep -iE 'genesis|system|orderer' | head -n 1)"
CHANNEL_PROFILE="$(echo "$PROFILES" | grep -viE 'genesis|system|orderer' | head -n 1)"

echo "GENESIS_PROFILE=$GENESIS_PROFILE"
echo "CHANNEL_PROFILE=$CHANNEL_PROFILE"

docker run --rm -v "$FABRIC_DIR:/work" -w /work hyperledger/fabric-tools:2.5 bash -lc "
set -e
cryptogen generate --config=crypto-config.yaml --output=crypto-config
configtxgen -configPath /work -profile ${GENESIS_PROFILE} -channelID system-channel -outputBlock channel-artifacts/genesis.block
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -outputCreateChannelTx channel-artifacts/dtchannel.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org1MSP -outputAnchorPeersUpdate channel-artifacts/Org1MSPanchors.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org2MSP -outputAnchorPeersUpdate channel-artifacts/Org2MSPanchors.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org3MSP -outputAnchorPeersUpdate channel-artifacts/Org3MSPanchors.tx
"

cp channel-artifacts/genesis.block genesis.block
cp channel-artifacts/dtchannel.tx dtchannel.tx
cp channel-artifacts/*anchors.tx .

echo "Creating required volumes"
for v in \
exp_orderer1-data \
exp_orderer2-data \
exp_orderer3-data \
exp_peer0-org1-data \
exp_peer0-org2-data \
exp_peer0-org3-data \
exp_peer0org1-data \
exp_peer0org2-data \
exp_peer0org3-data \
peer0org1data \
peer0org2data \
peer0org3data \
orderer1-data \
orderer2-data \
orderer3-data
do
  docker volume inspect "$v" >/dev/null 2>&1 || docker volume create "$v"
done

echo "Starting Fabric"
docker compose -f docker-compose.yaml config >/tmp/fabric_highrate_compose.yaml
docker compose -f docker-compose.yaml up -d

sleep 15

echo "Container status"
docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|fabric|dtcc" || true

echo "Creating and verifying dtchannel"
bash "$ROOT/12_create_join_verify_dtchannel.sh"

echo "DONE"
echo "LOG=$LOG"
