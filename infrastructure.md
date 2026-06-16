# Infrastructure DT-Fabric-IPFS-2026
## 13 VMs OpenStack - RESEARCH_CLOUD_A

### Fabric Network (c8-30gb)
vm-orderer1  : <PRIVATE_IP>  - Orderer1 Raft leader
vm-orderer2  : <PRIVATE_IP>  - Orderer2
vm-orderer3  : <PRIVATE_IP>   - Orderer3
vm-peer0-org1: <PRIVATE_IP>   - Peer org1 (co-located caliper)
vm-peer0-org2: <PRIVATE_IP>  - Peer org2
vm-peer0-org3: <PRIVATE_IP>  - Peer org3

### Benchmark (c4-15gb)
vm-caliper   : <PRIVATE_IP>  - Caliper dédié
vm-faaast    : <PRIVATE_IP>    - Digital Twin FaaaST

### IPFS Cluster (c4-15gb)
vm-ipfs-1    : <PRIVATE_IP>  - IPFS node 1
vm-ipfs-2    : <PRIVATE_IP>   - IPFS node 2
vm-ipfs-3    : <PRIVATE_IP>  - IPFS node 3
vm-ipfs-4    : <PRIVATE_IP>   - IPFS node 4
vm-ipfs-5    : <PRIVATE_IP>   - IPFS node 5

## Configuration Finale Optimisée
BatchTimeout      : 500ms
MaxMessageCount   : 10000
PreferredMaxBytes : 50MB
AbsoluteMaxBytes  : 100MB
StateDB           : LevelDB
Consensus         : Raft (3 orderers)
GOMAXPROCS        : 8
CONCURRENCY       : 200

## Résultats Performance
vm-peer0-org1 w6  : 823 TPS (peak), 0 fail
vm-caliper    w6  : 749 TPS (peak), 0 fail
vm-faaast     w6  : 740 TPS (peak), 0 fail
