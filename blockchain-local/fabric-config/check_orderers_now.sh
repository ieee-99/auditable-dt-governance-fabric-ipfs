set -euo pipefail
KEY=~/.ssh/<SSH_KEY_NAME>

for ip in <PRIVATE_IP> <PRIVATE_IP> <PRIVATE_IP>; do
  echo "==== ORDERER NODE $ip ===="
  ssh -i "$KEY" -o StrictHostKeyChecking=no <REMOTE_USER>@"$ip" "set -e
CID=\$(sudo docker ps --filter label=com.docker.swarm.service.name=fabric_orderer1 -q | head -1 || true)
if [ -z \"\$CID\" ]; then
  CID=\$(sudo docker ps --filter label=com.docker.swarm.service.name=fabric_orderer2 -q | head -1 || true)
fi
if [ -z \"\$CID\" ]; then
  CID=\$(sudo docker ps --filter label=com.docker.swarm.service.name=fabric_orderer3 -q | head -1 || true)
fi

echo CID=\$CID
sudo docker ps --no-trunc | egrep 'fabric_orderer|CONTAINER ID' || true

if [ -n \"\$CID\" ]; then
  echo '-- env bootstrap --'
  sudo docker exec \$CID sh -lc 'env | egrep \"ORDERER_GENERAL_BOOTSTRAP|ORDERER_GENERAL_LOCALMSPID|ORDERER_GENERAL_TLS\" || true'
  echo '-- files --'
  sudo docker exec \$CID sh -lc 'ls -la /tmp/fabric-crypto 2>/dev/null || true'
  sudo docker exec \$CID sh -lc 'find /tmp/fabric-crypto -maxdepth 2 -type f -name \"genesis.block\" -o -name \"server.key\" -o -name \"priv_sk\" 2>/dev/null | sed -n \"1,80p\" || true'
  echo '-- last logs --'
  sudo docker logs --tail 120 \$CID | tail -120
fi
"
done
