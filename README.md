# Auditable Decision Governance for Industrial Digital Twins Using Hyperledger Fabric and IPFS

> Anonymized reproducibility package prepared for double-blind IEEE TII review.

## Overview

This repository contains the anonymized experimental implementation and benchmark evidence for an auditable decision-governance framework integrating Hyperledger Fabric, IPFS, and FA³ST-based Industrial Digital Twins.

The framework supports:

- Digital-twin decision submission and verification.
- Immutable decision anchoring on Hyperledger Fabric.
- Off-chain artifact storage and retrieval using a five-node IPFS setup.
- Controlled Fabric, IPFS, availability, CPU/memory, and DDoS-related benchmark evidence.
- Reviewer-requested application-layer malicious digital-twin decision flooding benchmarks.

Author names, personal paths, personal emails, institution-identifying details, and private credentials have been removed or replaced with neutral placeholders.

## Repository Structure

    auditable-dt-governance-fabric-ipfs/
    ├── README.md
    ├── infrastructure.md
    ├── docs/
    ├── reports/
    │   └── fabric-main/
    ├── resultats/
    │   ├── app-flood/
    │   ├── ipfs-bandwidth/
    │   ├── ddos/
    │   ├── caliper-ddos/
    │   ├── availability/
    │   └── cpu-memory/
    ├── ddos/
    ├── blockchain-local/
    ├── caliper-workspace/
    ├── benchmarks/
    ├── configs/
    ├── metrics/
    ├── app-flood-test/
    ├── local-scripts/
    └── validation/

## Infrastructure Summary

The experiments were conducted on an OpenStack-compatible research cloud using a private virtual network and a multi-VM deployment.

The evaluated environment includes:

- Three Hyperledger Fabric peer organizations.
- Three Raft orderers.
- One Caliper benchmarking node.
- One FA³ST Digital Twin service node.
- Five IPFS nodes.
- Dedicated scripts for controlled DDoS-related experiments.

Sensitive VM identifiers, personal local paths, institutional identifiers, and generated private credentials are not included.

## Software Stack

| Component | Version / Configuration |
|---|---|
| Hyperledger Fabric | 2.5.x |
| Hyperledger Caliper | 0.5.x |
| IPFS / Kubo | Off-chain content-addressed artifacts |
| IPFS Cluster | Five-node configuration |
| FA³ST Service | Digital Twin / AAS service |
| Docker / Docker Compose | Containerized deployment |
| Node.js | Caliper workload execution |
| Go | Fabric chaincode |
| Python | Metrics and DDoS-related scripts |

## Main Fabric Benchmark Evidence

Main Fabric benchmark reports are available in:

    reports/fabric-main/

Primary report:

    reports/fabric-main/report-final-20260221-2207.html

Additional reports are retained for comparison and reproducibility checks.

## Reviewer-Requested Malicious DT Decision Flooding Benchmarks

Reviewer-requested malicious digital-twin decision flooding evidence is provided in:

    resultats/app-flood/

### Main successful malicious benchmark

    resultats/app-flood/final_successful_runs/final-200k-w5-same-tps-malicious-dt-flood-20260509-122639/

This run evaluates malicious DT decision flooding at 500, 1000, 2000, and 3000 TPS target rates. Each round submitted 50,000 transactions with zero failed transactions in the reported table.

### Additional reviewer-requested benchmark

    resultats/app-flood/reviewer_requested_malicious_benchmarks/final-200k-w6-malicious-dt-flood-20260509-120441/

This run evaluates malicious DT decision flooding at 250, 500, 750, and 1000 TPS target rates.

### Diagnostic calibration run

    resultats/app-flood/diagnostic_runs/final-200k-malicious-dt-flood-20260509-084225/

This run is retained for transparency. It includes one round with transaction failures and is therefore not used as the main malicious-flood result.

## IPFS and DDoS Benchmark Evidence

IPFS and DDoS-related benchmark evidence is provided in:

    resultats/ipfs-bandwidth/
    resultats/ddos/
    resultats/caliper-ddos/
    resultats/availability/
    resultats/cpu-memory/
    ddos/

The repository includes:

- IPFS bandwidth and storage/retrieval JSON outputs.
- DDoS-related summary results.
- Caliper HTML reports for baseline, TCP stress, UDP stress, and after-attack phases.
- Availability and CPU/memory monitoring outputs.
- DDoS preparation and replay scripts.
- Dataset metadata JSON files.

Large generated CSV datasets are intentionally excluded from Git and documented through metadata files.

## Reproducibility

The repository provides benchmark configuration files, Caliper workload scripts, Fabric chaincode and deployment scripts, DDoS-related benchmark scripts, IPFS and monitoring outputs, HTML reports, result summaries, and reviewer-requested malicious benchmark evidence.

Generated private credentials, VM snapshots, large raw logs, dependency folders, and large generated datasets are excluded for security, portability, and double-blind compliance.

## Security and Double-Blind Policy

This repository excludes:

- Private keys.
- Generated MSP credentials.
- TLS key material.
- Generated crypto-config folders.
- Personal local paths.
- Personal emails and author-identifying information.
- Institution-identifying details.
- VM snapshots.
- Large raw logs.
- Dependency folders such as node_modules.
- Large generated CSV datasets.

See:

    docs/DOUBLE_BLIND_NOTICE.md
    docs/SECURITY_AND_EXCLUSIONS.md

## Citation

Citation information will be added after the double-blind review process.

For review purposes, this repository should be cited only as an anonymized reproducibility artifact associated with the submitted manuscript.

## License

This repository is provided for academic reproducibility and peer-review purposes.
