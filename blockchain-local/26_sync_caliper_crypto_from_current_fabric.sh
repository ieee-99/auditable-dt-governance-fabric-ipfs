set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
CAL="$ROOT/caliper-app-flood"
LOG="$ROOT/../resultats/app-flood/26_sync_caliper_crypto_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"
echo "CAL=$CAL"

rm -rf "$CAL/crypto"
mkdir -p "$CAL/crypto/org1" "$CAL/crypto/org2" "$CAL/crypto/org3" "$CAL/crypto/orderer"

copy_admin() {
  org="$1"
  ORG="org${org}"
  SRC="$FABRIC_DIR/crypto-config/peerOrganizations/${ORG}.example.com/users/Admin@${ORG}.example.com/msp"
  KEY=$(ls "$SRC/keystore/"* | head -1)
  CERT=$(ls "$SRC/signcerts/"* | head -1)

  cp "$KEY" "$CAL/crypto/${ORG}/admin-key.pem"
  cp "$CERT" "$CAL/crypto/${ORG}/admin-cert.pem"
  cp "$FABRIC_DIR/crypto-config/peerOrganizations/${ORG}.example.com/peers/peer0.${ORG}.example.com/tls/ca.crt" "$CAL/crypto/${ORG}/peer0-tls-ca.crt"
}

copy_admin 1
copy_admin 2
copy_admin 3

cp "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt" "$CAL/crypto/orderer/orderer1-tls-ca.crt"

echo "HASH CHECK AFTER SYNC"

echo "Fabric Org1 peer TLS"
shasum -a 256 "$FABRIC_DIR/crypto-config/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt"

echo "Caliper Org1 peer TLS"
shasum -a 256 "$CAL/crypto/org1/peer0-tls-ca.crt"

echo "Fabric orderer TLS"
shasum -a 256 "$FABRIC_DIR/crypto-config/ordererOrganizations/example.com/orderers/orderer1.example.com/tls/ca.crt"

echo "Caliper orderer TLS"
shasum -a 256 "$CAL/crypto/orderer/orderer1-tls-ca.crt"

echo "Fabric Org1 admin cert"
shasum -a 256 "$FABRIC_DIR/crypto-config/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp/signcerts/"*

echo "Caliper Org1 admin cert"
shasum -a 256 "$CAL/crypto/org1/admin-cert.pem"

echo "DONE"
echo "LOG=$LOG"
