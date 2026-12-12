#!/usr/bin/env bash
set -euo pipefail

output="artifacts/remediation-d3/$RID"
probe="docs/reviews/d3-impl-01-r5-r3/evidence/differential/probe"
historical="docs/reviews/d3-impl-01-r5-r3/evidence/fixtures-corrected-reference.json"
helper="qualification/PolicyStore.Remediation/differential.py"
mkdir -p "$output"
python "$helper" successor "$output/fixtures.remediation.1.json" | tee "$output/fixtures-sha.log"

failed=0
for TFM in net8.0 net10.0; do
    export TFM
    cell="$output/$TFM"
    for suite in historical successor; do
        fixture="$historical"
        if [[ "$suite" == successor ]]; then fixture="$output/fixtures.remediation.1.json"; fi
        dir="$cell/$suite"
        mkdir -p "$dir"
        result=0
        FIXTURES_PATH="$fixture" EVIDENCE_DIR="$dir" SCRATCH_PATH="r5r3-work/remediation-$RID-$TFM-$suite" \
            bash scripts/run-differential.sh || result=$?
        printf '%s\n' "$result" > "$dir/exit.txt"
    done
    python "$helper" audit "$cell" || failed=1
    dotnet "$probe/bin/Release/$TFM/PrepProbe.dll" self-test "$ORACLE_PATH" "$cell/self-test.json" || failed=1
    bash scripts/verify-adjudicator.sh || failed=1
    adjudicator="artifacts/r5r3-differential/$RID/$TFM/adjudicator-outcome.json"
    if [[ -s "$adjudicator" ]]; then cp "$adjudicator" "$cell/adjudicator-outcome.json"; else failed=1; fi
done
exit "$failed"
