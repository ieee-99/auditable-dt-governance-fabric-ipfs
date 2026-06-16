#!/bin/bash
set -euo pipefail
cd <LOCAL_WORKSPACE>/blockchain-local/fabric-config

docker run --rm -v "$PWD:/work" -w /work hyperledger/fabric-tools:2.5 bash -c "
cryptogen generate --config=crypto-config.yaml --output=crypto-config
"

ls -la crypto-config/
