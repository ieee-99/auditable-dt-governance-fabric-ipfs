#!/bin/bash
set -euo pipefail
cd <LOCAL_WORKSPACE>/blockchain-local/fabric-config

PROFILES=$(docker run --rm -v "$PWD:/work" -w /work hyperledger/fabric-tools:2.5 configtxgen -inspectProfile configtx.yaml 2>&1 | grep -oP '(?<=Available profiles: ).*')

echo "Profiles:"
echo "$PROFILES"

GENESIS_PROFILE=$(echo "$PROFILES" | grep -iE 'genesis|system|orderer' | head -n 1)
if [ -z "$GENESIS_PROFILE" ]; then GENESIS_PROFILE=$(echo "$PROFILES" | head -n 1); fi

CHANNEL_PROFILE=$(echo "$PROFILES" | grep -viE 'genesis|system|orderer' | head -n 1)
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
