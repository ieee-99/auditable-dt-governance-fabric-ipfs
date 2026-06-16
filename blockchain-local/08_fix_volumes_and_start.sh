set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
LOG="$ROOT/../resultats/app-flood/08_fix_volumes_and_start_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"

cd "$ROOT"

echo "Regenerating artifacts"
bash ./01_generate_artifacts.sh

echo "Synchronizing generated artifacts into fabric-config"
rm -rf "$FABRIC_DIR/crypto-config" "$FABRIC_DIR/channel-artifacts"
mkdir -p "$FABRIC_DIR"

cp -R "$ROOT/crypto-config" "$FABRIC_DIR/crypto-config"
cp -R "$ROOT/channel-artifacts" "$FABRIC_DIR/channel-artifacts"

if [ -f "$ROOT/channel-artifacts/genesis.block" ]; then
  cp "$ROOT/channel-artifacts/genesis.block" "$FABRIC_DIR/genesis.block"
fi

if [ -f "$ROOT/channel-artifacts/dtchannel.tx" ]; then
  cp "$ROOT/channel-artifacts/dtchannel.tx" "$FABRIC_DIR/dtchannel.tx"
fi

for f in "$ROOT"/channel-artifacts/*anchors.tx
do
  [ -f "$f" ] && cp "$f" "$FABRIC_DIR/"
done

echo "Creating external Docker volumes required by compose"
grep -n "external:" -B 2 "$FABRIC_DIR/docker-compose.yaml" || true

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

echo "Checking required crypto paths"
test -d "$FABRIC_DIR/crypto-config"
find "$FABRIC_DIR/crypto-config" -maxdepth 4 -type d | head -40

echo "Validating compose"
cd "$FABRIC_DIR"
docker compose -f docker-compose.yaml config >/tmp/fabric_compose_validated.yaml

echo "Starting Fabric containers"
docker compose -f docker-compose.yaml up -d

sleep 8

echo "Fabric containers"
docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|fabric|dtcc" || true

echo "Recent peer/orderer logs if any container exited"
for c in orderer1.example.com orderer2.example.com orderer3.example.com peer0.org1.example.com peer0.org2.example.com peer0.org3.example.com
do
  status=$(docker inspect --format '{{.State.Status}}' "$c" 2>/dev/null || echo missing)
  echo "===== $c status=$status ====="
  if [ "$status" != "running" ]; then
    docker logs --tail 80 "$c" 2>&1 || true
  fi
done

echo "DONE"
echo "LOG=$LOG"
