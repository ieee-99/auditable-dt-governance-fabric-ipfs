set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
CC_SRC="$ROOT/chaincode/decision-contract/go"
LOG="$ROOT/../resultats/app-flood/14a_prepare_decision_vendor_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"

exec > >(tee -a "$LOG") 2>&1

echo "CC_SRC=$CC_SRC"

test -f "$CC_SRC/main.go"
test -f "$CC_SRC/go.mod"
test -f "$CC_SRC/go.sum"

echo "Testing Go image"
docker run --rm golang:1.22-bookworm sh -lc 'which go && go version'

echo "Preparing vendor"
docker run --rm \
  -v "$CC_SRC:/src" \
  -w /src \
  golang:1.22-bookworm \
  sh -lc '
    set -e
    which go
    go version
    go mod tidy
    rm -rf vendor
    go mod vendor
    test -d vendor
    find vendor -maxdepth 2 -type d | head
    ls -lah go.mod go.sum
  '

echo "Checking vendor"
test -d "$CC_SRC/vendor"
du -sh "$CC_SRC/vendor"

echo "DONE"
echo "LOG=$LOG"
