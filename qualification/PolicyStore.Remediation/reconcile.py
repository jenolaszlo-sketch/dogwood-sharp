"""Reconcile Stryker's original mutant population without using its score."""
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import sys

LABELS = {
    "Killed": "killed", "Survived": "survived", "Timeout": "timeout",
    "NoCoverage": "noCoverage", "CompileError": "compileError", "Ignored": "excluded",
    "RuntimeError": "runtimeError", "Pending": "pending"
}


def run(native_report, output):
    raw = native_report.read_bytes()
    report = json.loads(raw)
    ids = set()
    population = []
    statuses = Counter()
    for path, file in report["files"].items():
        for mutant in file["mutants"]:
            key = mutant["id"]
            if key in ids:
                raise ValueError(f"Duplicate mutant {key}")
            ids.add(key)
            status = mutant["status"]
            bucket = LABELS.get(status, "unknown")
            statuses[bucket] += 1
            population.append({
                "id": key, "file": path, "nativeStatus": status, "classification": bucket,
                "operator": mutant["mutatorName"], "location": mutant["location"],
                "replacement": mutant["replacement"], "statusReason": mutant.get("statusReason")
            })

    total = sum(statuses.values())
    denominator = statuses["killed"] + statuses["survived"]
    result = {
        "commit": os.getenv("GITHUB_SHA"), "runId": os.getenv("GITHUB_RUN_ID"),
        "runAttempt": os.getenv("GITHUB_RUN_ATTEMPT"), "nativeReportSha256": hashlib.sha256(raw).hexdigest(),
        "total": total, "counts": {label: statuses[label] for label in [*LABELS.values(), "unknown"]},
        "denominatorDefinition": "Killed + Survived only. All other statuses reported separately.",
        "executedDecisionDenominator": denominator,
        "decisiveKillRatio": statuses["killed"] / denominator if denominator else None,
        "allReportedKillRatio": statuses["killed"] / total if total else None,
        "mutants": population
    }
    output.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    if not total or len(population) != total or not denominator or any(
        statuses[name] for name in ("unknown", "pending", "runtimeError")
    ):
        raise SystemExit("Native population is empty, incomplete or contains an infrastructure outcome.")


if __name__ == "__main__":
    run(Path(sys.argv[1]), Path(sys.argv[2]))
