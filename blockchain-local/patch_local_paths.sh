set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
LOG="$ROOT/../resultats/app-flood/02_patch_local_paths_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"

exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"

find "$ROOT" -name ".DS_Store" -delete

if [ ! -d "$ROOT/crypto-config" ] && [ -d "$ROOT/fabric-config/crypto-config" ]; then
  ln -s fabric-config/crypto-config "$ROOT/crypto-config"
fi

find "$ROOT" -type f \( -name "*.sh" -o -name "*.yaml" -o -name "*.yml" -o -name "*.json" \) \
  -not -path "*/vendor/*" \
  -print0 | while IFS= read -r -d '' f
do
  perl -0777 -i -pe "s#<LOCAL_WORKSPACE>/blockchain-local#$ROOT#g; s#<LOCAL_WORKSPACE>/blockchain-local#$ROOT#g; s#<LOCAL_WORKSPACE>/blockchain-local#$ROOT#g" "$f"
done

chmod +x "$ROOT"/*.sh 2>/dev/null || true
chmod +x "$ROOT/fabric-config"/*.sh 2>/dev/null || true

echo "REMAINING_BAD_REFERENCES"
grep -RInE "<LOCAL_WORKSPACE>/blockchain-local|<LOCAL_WORKSPACE>/blockchain-local|<LOCAL_WORKSPACE>/blockchain-local" "$ROOT" \
  --exclude-dir=vendor \
  --exclude="*.tar.gz" \
  --exclude="*.zip" \
  --exclude="*.png" \
  --exclude="*.pdf" \
  || true

echo "CLOUD_REFERENCES_LEFT"
grep -RInE "192\.168|206\.|openstack|RESEARCH_CLOUD_A|RESEARCH_CLOUD_B|<REMOTE_USER>@" "$ROOT" \
  --exclude-dir=vendor \
  --exclude="*.tar.gz" \
  --exclude="*.zip" \
  --exclude="*.png" \
  --exclude="*.pdf" \
  || true

echo "ROOT_FILES"
ls -la "$ROOT"

echo "FABRIC_CONFIG_FILES"
ls -la "$ROOT/fabric-config"

echo "DONE"
echo "LOG=$LOG"
