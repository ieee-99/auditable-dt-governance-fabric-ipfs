# Security and Exclusions

The repository excludes sensitive and non-portable artifacts that should not be published in an open double-blind review artifact.

Excluded materials include private keys, generated MSP credentials, TLS key material, generated crypto-config folders, node_modules folders, VM snapshots, local package caches, very large logs, and large generated CSV datasets.

Where large raw data files are excluded, the repository retains metadata, scripts, summaries, and processed benchmark outputs sufficient to document the experimental process.
