set -e

ROOT="<LOCAL_WORKSPACE>/blockchain-local"
FABRIC_DIR="$ROOT/fabric-config"
CAL="$ROOT/caliper-app-flood"
LOG="$ROOT/../resultats/app-flood/16_prepare_caliper_app_flood_local_$(date +%Y%m%d-%H%M%S).log"

mkdir -p "$ROOT/../resultats/app-flood"
exec > >(tee -a "$LOG") 2>&1

echo "ROOT=$ROOT"
echo "FABRIC_DIR=$FABRIC_DIR"
echo "CAL=$CAL"

rm -rf "$CAL"
mkdir -p "$CAL/crypto/org1" "$CAL/crypto/org2" "$CAL/crypto/org3" "$CAL/crypto/orderer" "$CAL/workloads" "$CAL/results"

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

cat > "$CAL/connection-org1-local.json" <<'JSON'
{
  "name": "dtchannel-local",
  "version": "1.0.0",
  "client": {
    "organization": "Org1",
    "connection": {
      "timeout": {
        "peer": { "endorser": "300" },
        "orderer": "300"
      }
    }
  },
  "organizations": {
    "Org1": {
      "mspid": "Org1MSP",
      "peers": ["peer0.org1.example.com"]
    },
    "Org2": {
      "mspid": "Org2MSP",
      "peers": ["peer0.org2.example.com"]
    },
    "Org3": {
      "mspid": "Org3MSP",
      "peers": ["peer0.org3.example.com"]
    }
  },
  "peers": {
    "peer0.org1.example.com": {
      "url": "grpcs://localhost:7051",
      "tlsCACerts": { "path": "crypto/org1/peer0-tls-ca.crt" },
      "grpcOptions": {
        "ssl-target-name-override": "peer0.org1.example.com",
        "hostnameOverride": "peer0.org1.example.com"
      }
    },
    "peer0.org2.example.com": {
      "url": "grpcs://localhost:8051",
      "tlsCACerts": { "path": "crypto/org2/peer0-tls-ca.crt" },
      "grpcOptions": {
        "ssl-target-name-override": "peer0.org2.example.com",
        "hostnameOverride": "peer0.org2.example.com"
      }
    },
    "peer0.org3.example.com": {
      "url": "grpcs://localhost:9051",
      "tlsCACerts": { "path": "crypto/org3/peer0-tls-ca.crt" },
      "grpcOptions": {
        "ssl-target-name-override": "peer0.org3.example.com",
        "hostnameOverride": "peer0.org3.example.com"
      }
    }
  },
  "orderers": {
    "orderer1.example.com": {
      "url": "grpcs://localhost:7050",
      "tlsCACerts": { "path": "crypto/orderer/orderer1-tls-ca.crt" },
      "grpcOptions": {
        "ssl-target-name-override": "orderer1.example.com",
        "hostnameOverride": "orderer1.example.com"
      }
    }
  },
  "channels": {
    "dtchannel": {
      "orderers": ["orderer1.example.com"],
      "peers": {
        "peer0.org1.example.com": {
          "endorsingPeer": true,
          "chaincodeQuery": true,
          "ledgerQuery": true,
          "eventSource": true
        },
        "peer0.org2.example.com": {
          "endorsingPeer": true,
          "chaincodeQuery": true,
          "ledgerQuery": true,
          "eventSource": true
        },
        "peer0.org3.example.com": {
          "endorsingPeer": true,
          "chaincodeQuery": true,
          "ledgerQuery": true,
          "eventSource": true
        }
      }
    }
  }
}
JSON

cat > "$CAL/networkconfig-local.yaml" <<'EOF2'
name: Fabric
version: "2.0.0"

caliper:
  blockchain: fabric

channels:
  - channelName: dtchannel
    contracts:
      - id: decision

organizations:
  - mspid: Org1MSP
    identities:
      certificates:
        - name: AdminOrg1A
          clientPrivateKey:
            path: crypto/org1/admin-key.pem
          clientSignedCert:
            path: crypto/org1/admin-cert.pem
    connectionProfile:
      path: connection-org1-local.json
      discover: false
EOF2

cat > "$CAL/workloads/appFloodDecisionUnique.js" <<'EOF2'
'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class AppFloodDecisionUnique extends WorkloadModuleBase {
  constructor() {
    super();
    this.txIndex = 0;
  }

  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    this.workerIndex = workerIndex;
    this.contractId = roundArguments.contractId || 'decision';
    this.contractFunction = roundArguments.contractFunction || 'SubmitDecision';
    this.assetPrefix = roundArguments.assetPrefix || 'DT_APPF_UNIQUE';
    this.dtId = roundArguments.dtId || 'DT_MALICIOUS_UNIQUE';
  }

  async submitTransaction() {
    const ts = Date.now();
    const id = `${this.assetPrefix}_w${this.workerIndex}_${ts}_${this.txIndex++}`;
    const context = {
      worker: this.workerIndex,
      ts,
      attackType: 'application_layer_decision_flooding',
      mode: 'unique',
      source: this.dtId
    };

    return this.sutAdapter.sendRequests({
      contractId: this.contractId,
      contractFunction: this.contractFunction,
      invokerIdentity: 'AdminOrg1A',
      contractArguments: [
        id,
        this.dtId,
        'rule_app_flood_unique',
        'APP_FLOOD_ACTION',
        'MEDIUM',
        JSON.stringify(context),
        'QmAppFloodUnique'
      ],
      timeout: 30
    });
  }
}

module.exports.createWorkloadModule = () => new AppFloodDecisionUnique();
EOF2

cat > "$CAL/workloads/appFloodDecisionDuplicate.js" <<'EOF2'
'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class AppFloodDecisionDuplicate extends WorkloadModuleBase {
  constructor() {
    super();
    this.txIndex = 0;
  }

  async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
    await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    this.workerIndex = workerIndex;
    this.contractId = roundArguments.contractId || 'decision';
    this.contractFunction = roundArguments.contractFunction || 'SubmitDecision';
    this.dtId = roundArguments.dtId || 'DT_MALICIOUS_DUPLICATE';
    this.fixedDecisionId = roundArguments.fixedDecisionId || `DT_APPF_DUPLICATE_FIXED_${Date.now()}`;
  }

  async submitTransaction() {
    const ts = Date.now();
    const context = {
      worker: this.workerIndex,
      txIndex: this.txIndex++,
      ts,
      attackType: 'application_layer_decision_flooding',
      mode: 'duplicate',
      source: this.dtId
    };

    return this.sutAdapter.sendRequests({
      contractId: this.contractId,
      contractFunction: this.contractFunction,
      invokerIdentity: 'AdminOrg1A',
      contractArguments: [
        this.fixedDecisionId,
        this.dtId,
        'rule_app_flood_duplicate',
        'APP_FLOOD_DUPLICATE_ACTION',
        'MEDIUM',
        JSON.stringify(context),
        'QmAppFloodDuplicate'
      ],
      timeout: 30
    });
  }
}

module.exports.createWorkloadModule = () => new AppFloodDecisionDuplicate();
EOF2

cat > "$CAL/benchconfig-app-flood-smoke.yaml" <<'EOF2'
test:
  name: app-layer-decision-flooding-smoke
  description: Local smoke test for application-layer DT decision flooding
  workers:
    number: 2
  rounds:
    - label: unique-decision-flood-smoke
      txNumber: 20
      rateControl:
        type: fixed-rate
        opts:
          tps: 5
      workload:
        module: workloads/appFloodDecisionUnique.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          assetPrefix: DT_APPF_SMOKE_UNIQUE
          dtId: DT_MALICIOUS_UNIQUE

    - label: duplicate-decision-flood-smoke
      txNumber: 20
      rateControl:
        type: fixed-rate
        opts:
          tps: 5
      workload:
        module: workloads/appFloodDecisionDuplicate.js
        arguments:
          contractId: decision
          contractFunction: SubmitDecision
          dtId: DT_MALICIOUS_DUPLICATE
          fixedDecisionId: DT_APPF_SMOKE_DUPLICATE_FIXED
EOF2

echo "Checking Caliper command"
if [ -x "<LOCAL_WORKSPACE>/caliper-workspace/node_modules/.bin/caliper" ]; then
  echo "<LOCAL_WORKSPACE>/caliper-workspace/node_modules/.bin/caliper" > "$CAL/caliper_cmd.txt"
elif [ -x "$CAL/node_modules/.bin/caliper" ]; then
  echo "$CAL/node_modules/.bin/caliper" > "$CAL/caliper_cmd.txt"
else
  cd "$CAL"
  npm init -y
  npm install @hyperledger/caliper-cli@0.5.0 @hyperledger/caliper-core@0.5.0
  echo "$CAL/node_modules/.bin/caliper" > "$CAL/caliper_cmd.txt"
fi

cat "$CAL/caliper_cmd.txt"

echo "Prepared files"
find "$CAL" -maxdepth 3 -type f | sort

echo "DONE"
echo "LOG=$LOG"
