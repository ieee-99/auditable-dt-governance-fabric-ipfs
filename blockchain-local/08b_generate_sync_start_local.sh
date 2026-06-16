set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
LOG="$ROOT/../resultats/app-flood/08b_generate_sync_start_local_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"

test -f "$FABRIC_DIR/configtx.yaml"
test -f "$FABRIC_DIR/crypto-config.yaml"
test -f "$FABRIC_DIR/docker-compose.yaml"

echo "Stopping old local Fabric containers"
cd "$FABRIC_DIR"
docker compose -f docker-compose.yaml down --remove-orphans 2>/dev/null || true

NAMES=$(docker ps -a --format '{{.Names}}' | grep -E '^(orderer[123]\.example\.com|peer0\.org[123]\.example\.com|dev-peer0\.org[123]\.example\.com)' || true)
if [ -n "$NAMES" ]; then
  echo "$NAMES" | xargs docker rm -f
fi

echo "Cleaning generated artifacts"
rm -rf "$FABRIC_DIR/crypto-config"
rm -rf "$FABRIC_DIR/channel-artifacts"
rm -f "$FABRIC_DIR/genesis.block"
rm -f "$FABRIC_DIR/dtchannel.tx"
rm -f "$FABRIC_DIR/"*anchors.tx
mkdir -p "$FABRIC_DIR/channel-artifacts"

echo "Detecting Fabric profiles"
cd "$FABRIC_DIR"

PROFILES="$(python3 - <<'PY'
import re
profiles=[]
in_profiles=False
with open("configtx.yaml","r",encoding="utf-8") as f:
    for line in f:
        if re.match(r'^Profiles:\s*$', line):
            in_profiles=True
            continue
        if in_profiles:
            if re.match(r'^[^\s]', line):
                break
            m=re.match(r'^\s{2}([A-Za-z0-9._-]+):\s*$', line)
            if m:
                profiles.append(m.group(1))
print("\n".join(profiles))
PY
)"

if [ -z "$PROFILES" ]; then
  echo "Aucun profile trouvé dans fabric-config/configtx.yaml"
  exit 1
fi

echo "Profiles:"
echo "$PROFILES"

GENESIS_PROFILE="$(echo "$PROFILES" | grep -iE 'genesis|system|orderer' | head -n 1)"
if [ -z "$GENESIS_PROFILE" ]; then GENESIS_PROFILE="$(echo "$PROFILES" | head -n 1)"; fi

CHANNEL_PROFILE="$(echo "$PROFILES" | grep -viE 'genesis|system|orderer' | head -n 1)"
if [ -z "$CHANNEL_PROFILE" ]; then CHANNEL_PROFILE="$GENESIS_PROFILE"; fi

echo "GENESIS_PROFILE=$GENESIS_PROFILE"
echo "CHANNEL_PROFILE=$CHANNEL_PROFILE"

echo "Generating crypto and channel artifacts"
docker run --rm -v "$FABRIC_DIR:/work" -w /work hyperledger/fabric-tools:2.5 bash -lc "
set -euo pipefail
cryptogen generate --config=crypto-config.yaml --output=crypto-config
configtxgen -configPath /work -profile ${GENESIS_PROFILE} -channelID system-channel -outputBlock channel-artifacts/genesis.block
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -outputCreateChannelTx channel-artifacts/dtchannel.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org1MSP -outputAnchorPeersUpdate channel-artifacts/Org1MSPanchors.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org2MSP -outputAnchorPeersUpdate channel-artifacts/Org2MSPanchors.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org3MSP -outputAnchorPeersUpdate channel-artifacts/Org3MSPanchors.tx
"

cp "$FABRIC_DIR/channel-artifacts/genesis.block" "$FABRIC_DIR/genesis.block"
cp "$FABRIC_DIR/channel-artifacts/dtchannel.tx" "$FABRIC_DIR/dtchannel.tx"
cp "$FABRIC_DIR/channel-artifacts/"*anchors.tx "$FABRIC_DIR/"

echo "Creating external volumes required by compose"
for v in \
exp_orderer1-data \
exp_orderer2-data \
exp_orderer3-data \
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

echo "Validating compose"
docker compose -f docker-compose.yaml config >/tmp/fabric_compose_validated.yaml

echo "Starting Fabric containers"
docker compose -f docker-compose.yaml up -d

sleep 10

echo "Container status"
docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|fabric|dtcc" || true

echo "Failed container logs"
for c in orderer1.example.com orderer2.example.com orderer3.example.com peer0.org1.example.com peer0.org2.example.com peer0.org3.example.com
do
  status=$(docker inspect --format '{{.State.Status}}' "$c" 2>/dev/null || echo missing)
  echo "===== $c status=$status ====="
  if [ "$status" != "running" ]; then
    docker logs --tail 100 "$c" 2>&1 || true
  fi
done

echo "DONE"
echo "LOG=$LOG"
