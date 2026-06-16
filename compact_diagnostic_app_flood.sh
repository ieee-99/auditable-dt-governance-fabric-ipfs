set -e

ROOT="<LOCAL_WORKSPACE>"
LOG="$ROOT/resultats/app-flood/final-200k-malicious-dt-flood-20260509-084225/final_200k_malicious_dt_decision_flood_20260509-084225.log"
OUT="$ROOT/resultats/app-flood/final-200k-malicious-dt-flood-20260509-084225/compact-diagnostic"
SUMMARY="$OUT/summary.txt"

mkdir -p "$OUT"
: > "$SUMMARY"

echo "===== LOG FILE =====" | tee -a "$SUMMARY"
echo "$LOG" | tee -a "$SUMMARY"

echo "" | tee -a "$SUMMARY"
echo "===== FINAL CALIPER TABLE =====" | tee -a "$SUMMARY"
grep -A25 "All test results" "$LOG" | tail -35 | tee -a "$SUMMARY"

echo "" | tee -a "$SUMMARY"
echo "===== ERROR TYPE COUNTS =====" | tee -a "$SUMMARY"

for pattern in \
"No valid responses from any peers" \
"Broadcast Client" \
"not connected" \
"deadline" \
"timeout" \
"SERVICE_UNAVAILABLE" \
"MVCC" \
"already exists" \
"ENDORSEMENT" \
"status:500" \
"Failed to perform submit transaction"
do
  count=$(grep -c "$pattern" "$LOG" 2>/dev/null || true)
  printf "%-45s %s\n" "$pattern" "$count" | tee -a "$SUMMARY"
done

echo "" | tee -a "$SUMMARY"
echo "===== FIRST 20 ERROR EXAMPLES =====" | tee -a "$SUMMARY"
grep -nEi "No valid responses|Broadcast Client|not connected|deadline|timeout|SERVICE_UNAVAILABLE|MVCC|already exists|ENDORSEMENT|status:500|Failed to perform submit transaction" "$LOG" \
  | head -20 | tee -a "$SUMMARY" || true

echo "" | tee -a "$SUMMARY"
echo "===== WORKER CONFIGS FOUND =====" | tee -a "$SUMMARY"
find "$ROOT/benchmarks" "$ROOT/caliper-workspace" "$ROOT/blockchain-local/caliper-app-flood" \
  -type f \( -name "*.yaml" -o -name "*.yml" \) 2>/dev/null \
  | while read f
do
  if grep -q "workers:" "$f"; then
    echo "--- $f" | tee -a "$SUMMARY"
    grep -nA3 "workers:" "$f" | head -5 | tee -a "$SUMMARY"
  fi
done

echo "" | tee -a "$SUMMARY"
echo "===== FABRIC CONTAINERS =====" | tee -a "$SUMMARY"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' | grep -Ei "orderer|peer0|decision" | tee -a "$SUMMARY" || true

echo "" | tee -a "$SUMMARY"
echo "===== PEER0.ORG1 ERRORS AROUND FAILURE WINDOW =====" | tee -a "$SUMMARY"
docker logs --since "2026-05-09T12:45:30" --until "2026-05-09T12:47:30" peer0.org1.example.com 2>&1 \
  | grep -Ei "error|warn|panic|timeout|deadline|grpc|endorsement|chaincode|deliver|broadcast|connection|reset|refused|failed" \
  | head -40 | tee -a "$SUMMARY" || true

echo "" | tee -a "$SUMMARY"
echo "===== ORDERER1 ERRORS AROUND FAILURE WINDOW =====" | tee -a "$SUMMARY"
docker logs --since "2026-05-09T12:45:30" --until "2026-05-09T12:47:30" orderer1.example.com 2>&1 \
  | grep -Ei "error|warn|panic|timeout|deadline|broadcast|deliver|raft|consensus|connection|reset|refused|failed" \
  | head -40 | tee -a "$SUMMARY" || true

echo "" | tee -a "$SUMMARY"
echo "SUMMARY=$SUMMARY" | tee -a "$SUMMARY"
