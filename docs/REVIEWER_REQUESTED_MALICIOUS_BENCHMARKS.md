# Reviewer-Requested Malicious DT Decision Flood Benchmarks

This folder contains anonymized evidence for the additional application-layer malicious digital-twin decision flooding benchmarks requested during review.

## Main successful malicious benchmark

Path:

`resultats/app-flood/final_successful_runs/final-200k-w5-same-tps-malicious-dt-flood-20260509-122639/`

This run evaluates malicious DT decision flooding at 500, 1000, 2000, and 3000 TPS target rates. Each round submitted 50,000 transactions, with zero failed transactions in the reported table.

## Additional reviewer benchmark

Path:

`resultats/app-flood/reviewer_requested_malicious_benchmarks/final-200k-w6-malicious-dt-flood-20260509-120441/`

This additional run evaluates malicious DT decision flooding at 250, 500, 750, and 1000 TPS target rates. The run is included as supplementary reviewer-requested evidence.

## Diagnostic calibration run

Path:

`resultats/app-flood/diagnostic_runs/final-200k-malicious-dt-flood-20260509-084225/`

This run is retained for transparency. It includes one round with transaction failures and is therefore not used as the main malicious-flood result.

## Excluded large logs

Large raw logs are excluded from the Git repository to keep the anonymized artifact lightweight. The repository keeps the final tables, benchmark configurations, workload scripts, HTML reports, and diagnostic summaries needed to verify the reported results.
