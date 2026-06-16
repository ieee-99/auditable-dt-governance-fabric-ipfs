#!/bin/bash
RESULTS_DIR=~/DT-Fabric-IPFS-2026/resultats
CALIPER_DIR=~/exp_dt_ipfs_fabric/cloud/caliper/caliper-workspace
COLLECT=~/DT-Fabric-IPFS-2026/resultats/collect-metrics.sh
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
KEY=~/.ssh/<SSH_KEY_NAME>

source ~/.nvm/nvm.sh && nvm use 16

echo "================================================"
echo "EXPÉRIENCE COMPLÈTE DDOS - $TIMESTAMP"
echo "================================================"

run_caliper() {
  phase=$1
  cd $CALIPER_DIR
  node_modules/.bin/caliper launch manager \
    --caliper-workspace . \
    --caliper-networkconfig networkconfig-dt-nodiscovery.yaml \
    --caliper-benchconfig benchconfig-50k-w6.yaml \
    --caliper-flow-only-test \
    --caliper-fabric-gateway-enabled
  cp report.html $RESULTS_DIR/caliper/${phase}_${TIMESTAMP}.html
  echo "Caliper $phase → $RESULTS_DIR/caliper/${phase}_${TIMESTAMP}.html"
}

echo ""
echo "=== PHASE 1: BASELINE ==="
bash $COLLECT baseline
run_caliper baseline
bash $COLLECT baseline_end

echo ""
echo "=== PHASE 2: ATTAQUE DDoS_TCP ==="
ssh -i $KEY <REMOTE_USER>@<PRIVATE_IP> "python3 ~/DT-Fabric-IPFS-2026/ddos/ddos-replay.py DDoS_TCP 120 20" &
ATTACK_PID=$!
sleep 5
bash $COLLECT under_attack_tcp
run_caliper under_attack_tcp
wait $ATTACK_PID
bash $COLLECT under_attack_tcp_end

echo ""
echo "=== PHASE 3: ATTAQUE DDoS_UDP ==="
ssh -i $KEY <REMOTE_USER>@<PRIVATE_IP> "python3 ~/DT-Fabric-IPFS-2026/ddos/ddos-replay.py DDoS_UDP 120 20" &
ATTACK_PID=$!
sleep 5
bash $COLLECT under_attack_udp
run_caliper under_attack_udp
wait $ATTACK_PID
bash $COLLECT under_attack_udp_end

echo ""
echo "=== PAUSE 30s RÉCUPÉRATION ==="
sleep 30

echo ""
echo "=== PHASE 4: APRÈS ATTAQUE ==="
bash $COLLECT recovery
run_caliper after_attack
bash $COLLECT recovery_end

echo ""
echo "================================================"
echo "EXPÉRIENCE TERMINÉE - $TIMESTAMP"
echo "Rapports: $RESULTS_DIR/caliper/"
echo "================================================"
ls -lh $RESULTS_DIR/caliper/*${TIMESTAMP}*
