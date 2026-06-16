set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
LOG="$ROOT/../resultats/app-flood/02_start_network_local_safe_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"

exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"

cd "$FABRIC_DIR"

echo "Checking docker compose file"
test -f docker-compose.yaml

echo "Validating docker compose"
docker compose -f docker-compose.yaml config >/tmp/fabric_compose_validated.yaml

echo "Starting Fabric containers"
docker compose -f docker-compose.yaml up -d

echo "Running containers"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "peer|orderer|fabric|ca|couch" || true

echo "DONE"
echo "LOG=$LOG"
