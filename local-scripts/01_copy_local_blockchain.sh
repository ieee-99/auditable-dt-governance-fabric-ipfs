set -e

SRC="<LOCAL_WORKSPACE>"
DST="<LOCAL_WORKSPACE>"
BLK="$DST/blockchain-local"
TS=$(date +%Y%m%d-%H%M%S)
LOG="$DST/resultats/app-flood/01_copy_local_blockchain_${TS}.log"

mkdir -p "$DST/resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "SOURCE=$SRC"
echo "DESTINATION=$BLK"

test -d "$SRC"
test -d "$DST"

mkdir -p "$BLK"

rsync -a "$SRC/fabric-config/" "$BLK/fabric-config/"
rsync -a "$SRC/config/" "$BLK/config/"
rsync -a "$SRC/chaincode/" "$BLK/chaincode/"

for f in \
01_generate_artifacts.sh \
02_start_network_and_channel.sh \
03_bootstrap_dtchannel.sh \
04_verify_dtchannel.sh \
05_make_dtcc_chaincode.sh \
06_deploy_dtcc_safe.sh \
start_all.sh \
stop_all.sh \
docker-compose-ipfs-local.yml \
docker-compose-aas.yml
do
  if [ -f "$SRC/$f" ]; then
    cp "$SRC/$f" "$BLK/$f"
    chmod +x "$BLK/$f" || true
  fi
done

echo "COPIED_FILES"
find "$BLK" -maxdepth 3 -type f | sort | sed "s#$BLK/##" | head -200

echo "PATH_REFERENCES_TO_CHECK"
grep -RInE "<LOCAL_WORKSPACE>|~/exp_dt_ipfs_fabric|<REMOTE_HOME>|192\.168|206\.|openstack|RESEARCH_CLOUD_A|RESEARCH_CLOUD_B|<REMOTE_USER>@" "$BLK" \
  --exclude-dir=vendor \
  --exclude="*.tar.gz" \
  --exclude="*.zip" \
  --exclude="*.png" \
  --exclude="*.pdf" \
  || true

echo "DONE"
echo "LOG=$LOG"
