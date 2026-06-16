set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
LOG="$ROOT/../resultats/app-flood/11_fix_missing_external_volumes_and_start_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"

cd "$FABRIC_DIR"

echo "Creating all possible external volumes required by the local compose file"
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

echo "Checking generated artifacts"
test -d "$FABRIC_DIR/crypto-config"
test -f "$FABRIC_DIR/genesis.block"
test -f "$FABRIC_DIR/dtchannel.tx"

echo "Validating compose"
docker compose -f docker-compose.yaml config >/tmp/fabric_compose_validated.yaml

echo "Starting Fabric containers"
docker compose -f docker-compose.yaml up -d

sleep 12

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
