set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
LOG="$ROOT/../resultats/app-flood/07_reset_local_fabric_state_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"

exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"

cd "$ROOT/fabric-config"

docker compose -f docker-compose.yaml down -v --remove-orphans 2>/dev/null || true

NAMES=$(docker ps -a --format '{{.Names}}' | grep -E '^(orderer[123]\.example\.com|peer0\.org[123]\.example\.com|dev-peer0\.org[123]\.example\.com)' || true)
if [ -n "$NAMES" ]; then
  echo "$NAMES" | xargs docker rm -f
fi

VOLUMES=$(docker volume ls -q | grep -E '(orderer|peer0org|fabric|dtcc|net_fabric)' || true)
if [ -n "$VOLUMES" ]; then
  echo "$VOLUMES" | xargs docker volume rm -f
fi

cd "$ROOT"

rm -rf fabric-config/crypto-config
rm -f fabric-config/genesis.block
rm -f fabric-config/dtchannel.tx
rm -f fabric-config/*anchors.tx
rm -f fabric-config/*.block
rm -f fabric-config/*.tar.gz
rm -f fabric-config/*.log

find "$ROOT" -name ".DS_Store" -delete

echo "Remaining Fabric containers"
docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|fabric|dtcc" || true

echo "Remaining Fabric volumes"
docker volume ls | grep -Ei "orderer|peer0org|fabric|dtcc|net_fabric" || true

echo "DONE"
echo "LOG=$LOG"
