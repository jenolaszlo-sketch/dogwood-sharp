"""Produce a versioned ED-02 input overlay and audit both full differential populations."""
import hashlib
import json
from pathlib import Path
import sys

CASE = "R3-C06-04-wrong-parent-type"
HISTORICAL = Path("docs/reviews/d3-impl-01-r5-r3/evidence/fixtures-corrected-reference.json")


def successor(destination):
    original_bytes = HISTORICAL.read_bytes()
    fixture = json.loads(original_bytes)
    original_schema = fixture["schemas"]["ownerReq"]
    rewritten_schema = original_schema.replace("entity User {", "entity User in [Group] {", 1)
    if rewritten_schema == original_schema or "ownerReqWithGroupMembership" in fixture["schemas"]:
        raise ValueError("The archived ED-02 schema changed")
    fixture["schemas"]["ownerReqWithGroupMembership"] = rewritten_schema
    rows = [item for item in fixture["cases"] if item["id"] == CASE]
    if len(rows) != 1 or rows[0]["schema"] != "ownerReq":
        raise ValueError("The archived ED-02 fixture changed")
    rows[0]["schema"] = "ownerReqWithGroupMembership"
    fixture["comment"] = "policy-store-remediation.1: declare the membership required by the original ED-02 policy."
    destination.write_text(json.dumps(fixture, indent=2) + "\n", encoding="utf-8")
    print("Historical fixture SHA-256", hashlib.sha256(original_bytes).hexdigest())
    print("Successor fixture SHA-256", hashlib.sha256(destination.read_bytes()).hexdigest())


def audit(root):
    witnesses = {}
    expected = {"historical": {CASE}, "successor": set()}
    for name in expected:
        raw = root / name / "observations-corrected-reference.json"
        report = json.loads(raw.read_bytes())
        cases = report["cases"]
        ids = {row["id"] for row in cases}
        failed = {row["id"] for row in cases if row["verdict"] != "pass"}
        pending = report["summary"]["pending"]
        witnesses[name] = {
            "cases": len(cases), "unique": len(ids), "failed": sorted(failed),
            "pending": pending, "expectedFailed": sorted(expected[name]),
            "sha256": hashlib.sha256(raw.read_bytes()).hexdigest(),
            "suiteExit": int((root / name / "exit.txt").read_text())
        }
        if len(cases) != 124 or len(ids) != 124 or pending or failed != expected[name]:
            witnesses[name]["failure"] = "Unexpected, incomplete or skipped historical/successor controls"
        if any(row["managed"].get("cleanAllow") for row in cases if row["id"] in failed):
            witnesses[name]["failure"] = "A failing control reported a clean grant"
    (root / "audit.json").write_text(json.dumps(witnesses, indent=2) + "\n", encoding="utf-8")
    if any("failure" in row for row in witnesses.values()):
        raise SystemExit("Full differential contract audit failed")


if __name__ == "__main__":
    {"successor": successor, "audit": audit}[sys.argv[1]](Path(sys.argv[2]))
