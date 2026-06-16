# IPFS and DDoS Benchmark Evidence

This directory contains anonymized benchmark evidence for IPFS storage/retrieval measurements, controlled TCP/UDP stress scenarios, availability monitoring, CPU/memory monitoring, and Caliper reports collected during the DDoS-related experiments.

## IPFS benchmark outputs

Path:

`resultats/ipfs-bandwidth/`

This folder contains JSON outputs for IPFS bandwidth and storage/retrieval measurements across baseline, TCP stress, UDP stress, and recovery phases.

## DDoS summary

Path:

`resultats/ddos/ddos-experiment-summary.json`

This file summarizes the controlled DDoS-related experiment, including baseline, under-attack, and after-attack measurements.

## Caliper reports

Path:

`resultats/caliper-ddos/`

This folder contains Hyperledger Caliper HTML reports for baseline, TCP stress, UDP stress, and after-attack phases.

## System monitoring

Paths:

`resultats/availability/`

`resultats/cpu-memory/`

These folders contain availability and system-resource monitoring outputs collected during the same experimental phases.

## DDoS scripts and dataset metadata

Path:

`ddos/`

The scripts used to prepare and replay the DDoS-related benchmark are included. Large CSV datasets are intentionally excluded from Git. Metadata JSON files are retained to document the dataset preparation process.
