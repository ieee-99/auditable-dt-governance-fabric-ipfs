set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CFG="$ROOT/fabric-config/configtx.yaml"
LOG="$ROOT/../resultats/app-flood/19_patch_orderer_batch_config_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "CFG=$CFG"

test -f "$CFG"

cp "$CFG" "$CFG.before_highrate_$(date +%Y%m%d-%H%M%S).bak"

python3 - <<'PY'
from pathlib import Path
import re

p = Path("<LOCAL_WORKSPACE>/blockchain-local/fabric-config/configtx.yaml")
s = p.read_text()

s = re.sub(r'(?m)^(\s*)BatchTimeout:\s*.*$', r'\1BatchTimeout: 500ms', s)
s = re.sub(r'(?m)^(\s*)MaxMessageCount:\s*.*$', r'\1MaxMessageCount: 10000', s)
s = re.sub(r'(?m)^(\s*)AbsoluteMaxBytes:\s*.*$', r'\1AbsoluteMaxBytes: 128 MB', s)
s = re.sub(r'(?m)^(\s*)PreferredMaxBytes:\s*.*$', r'\1PreferredMaxBytes: 128 MB', s)

p.write_text(s)
PY

echo "Updated batching parameters"
grep -nE "BatchTimeout|MaxMessageCount|AbsoluteMaxBytes|PreferredMaxBytes" "$CFG"

echo "DONE"
echo "LOG=$LOG"
