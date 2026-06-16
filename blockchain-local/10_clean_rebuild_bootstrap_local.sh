set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
LOG="$ROOT/../resultats/app-flood/10_clean_rebuild_bootstrap_local_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"

echo "Step 1 - Capture current Fabric volumes mounted by existing containers"
TMPVOLS="/tmp/fabric_volumes_to_remove_$(date +%s).txt"
: > "$TMPVOLS"

for c in $(docker ps -a --format '{{.Names}}' | grep -E '^(orderer[123]\.example\.com|peer0\.org[123]\.example\.com|dev-peer0\.org[123]\.example\.com)' || true)
do
  echo "Inspecting $c"
  docker inspect --format '{{range .Mounts}}{{if eq .Type "volume"}}{{.Name}}{{"\n"}}{{end}}{{end}}' "$c" >> "$TMPVOLS" 2>/dev/null || true
done

docker volume ls -q | grep -E '^(exp_orderer|exp_peer0|peer0org|orderer[123]-data|blockchain-local|blockchainlocal|fabric-config|net_orderer|dev-peer0|dtcc)' >> "$TMPVOLS" 2>/dev/null || true

sort -u "$TMPVOLS" > "${TMPVOLS}.uniq"

echo "Volumes targeted for removal"
cat "${TMPVOLS}.uniq" || true

echo "Step 2 - Stop and remove Fabric containers only"
NAMES=$(docker ps -a --format '{{.Names}}' | grep -E '^(orderer[123]\.example\.com|peer0\.org[123]\.example\.com|dev-peer0\.org[123]\.example\.com)' || true)
if [ -n "$NAMES" ]; then
  echo "$NAMES" | xargs docker rm -f
fi

echo "Step 3 - Remove captured Fabric volumes"
if [ -s "${TMPVOLS}.uniq" ]; then
  cat "${TMPVOLS}.uniq" | xargs docker volume rm -f || true
fi

echo "Step 4 - Clean local generated artifacts"
cd "$ROOT"
rm -rf "$FABRIC_DIR/crypto-config"
rm -rf "$FABRIC_DIR/channel-artifacts"
rm -f "$FABRIC_DIR/genesis.block"
rm -f "$FABRIC_DIR/dtchannel.tx"
rm -f "$FABRIC_DIR/"*anchors.tx
rm -rf "$ROOT/crypto-config"
rm -rf "$ROOT/channel-artifacts"
find "$ROOT" -name ".DS_Store" -delete

echo "Step 5 - Rebuild crypto, artifacts, volumes and start containers"
bash "$ROOT/08b_generate_sync_start_local.sh"

echo "Step 6 - Wait for containers to stabilize"
sleep 15

echo "Container status after start"
docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|dtcc" || true

echo "Step 7 - Bootstrap dtchannel"
bash "$ROOT/03_bootstrap_dtchannel.sh"

echo "Step 8 - Verify dtchannel"
bash "$ROOT/04_verify_dtchannel.sh"

echo "Final container status"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|dtcc" || true

echo "DONE"
echo "LOG=$LOG"
