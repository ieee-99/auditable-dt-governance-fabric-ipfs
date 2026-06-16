cd <LOCAL_WORKSPACE>/blockchain-local || exit 1

test -f ./configtx.yaml || exit 1
test -f ./crypto-config.yaml || exit 1

rm -rf crypto-config channel-artifacts system-genesis-block
mkdir -p crypto-config channel-artifacts

PROFILES="$(python3 - <<'PY'
import re
profiles=[]
in_profiles=False
with open("configtx.yaml","r",encoding="utf-8") as f:
    for line in f:
        if re.match(r'^Profiles:\s*$', line):
            in_profiles=True
            continue
        if in_profiles:
            if re.match(r'^[^\s]', line):
                break
            m=re.match(r'^\s{2}([A-Za-z0-9._-]+):\s*$', line)
            if m:
                profiles.append(m.group(1))
print("\n".join(profiles))
PY
)"

if [ -z "$PROFILES" ]; then
  echo "Aucun profile trouvé dans configtx.yaml"
  exit 1
fi

echo "Profiles:"
echo "$PROFILES"

GENESIS_PROFILE="$(echo "$PROFILES" | grep -iE 'genesis|system|orderer' | head -n 1)"
if [ -z "$GENESIS_PROFILE" ]; then GENESIS_PROFILE="$(echo "$PROFILES" | head -n 1)"; fi

CHANNEL_PROFILE="$(echo "$PROFILES" | grep -viE 'genesis|system|orderer' | head -n 1)"
if [ -z "$CHANNEL_PROFILE" ]; then CHANNEL_PROFILE="$GENESIS_PROFILE"; fi

echo "GENESIS_PROFILE=$GENESIS_PROFILE"
echo "CHANNEL_PROFILE=$CHANNEL_PROFILE"

docker run --rm -v "$PWD:/work" -w /work hyperledger/fabric-tools:2.5 bash -lc "
set -euo pipefail
cryptogen generate --config=crypto-config.yaml --output=crypto-config
configtxgen -configPath /work -profile ${GENESIS_PROFILE} -channelID system-channel -outputBlock channel-artifacts/genesis.block
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -outputCreateChannelTx channel-artifacts/dtchannel.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org1MSP -outputAnchorPeersUpdate channel-artifacts/Org1MSPanchors.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org2MSP -outputAnchorPeersUpdate channel-artifacts/Org2MSPanchors.tx
configtxgen -configPath /work -profile ${CHANNEL_PROFILE} -channelID dtchannel -asOrg Org3MSP -outputAnchorPeersUpdate channel-artifacts/Org3MSPanchors.tx
"

ls -lah channel-artifacts
test -f channel-artifacts/genesis.block
test -f channel-artifacts/dtchannel.tx
