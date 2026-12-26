"""Summarize six installed test passes without uploading the working directories."""

import json
from pathlib import Path
import sys

root = Path(sys.argv[1])
reports = sorted(root.glob("vlab-*/run-*/results.json"))
print("### Ubuntu AMD64 installed tests\n")
print("| Pass | Multiview | Lychnis | TexturedSurfaces | Lab tables opened |")
print("| --- | --- | --- | --- | --- |")
models = ("multiview", "lychnis", "textured-surfaces")
opened = 0
failed = False
for report in reports:
    data = json.loads(report.read_text())
    cases = data["cases"]
    failed |= any(not cases[m]["passed"] for m in models)
    outcomes = ["Pass" if cases[m]["passed"] else "Fail" for m in models]
    count = sum(step.endswith("/lab") for step in data["steps"])
    opened += count
    print("|", report.parent.name, "|", " | ".join(outcomes), "|", count, "/ 4 |")
    if data["failures"]:
        failed = True
        print(report.parent.name, *data["failures"], sep="\n", file=sys.stderr)

if reports:
    soft, hard = data["file_limits"]
    print(f'\n{data["os"]} ({data["arch"]}), open file limits {soft}/{hard}.')

hits = 0
for log in sorted(root.rglob("*.stderr")):
    lines = log.read_text(errors="replace").splitlines()
    diagnostic = any("FD_SETSIZE" in line for line in lines)
    if diagnostic:
        hits += 1
        print(f"::error::FD_SETSIZE in {log.relative_to(root)}", file=sys.stderr)
    if lines and (failed or len(reports) != 6 or diagnostic):
        print(log.relative_to(root), *lines[-15:], sep="\n  ", file=sys.stderr)

print(f"\n{opened}/24 lab tables opened. {hits} stderr logs contained `FD_SETSIZE`.")
if failed or len(reports) != 6 or opened != 24 or hits:
    sys.exit("One or more failures, missing results or FD_SETSIZE diagnostics")
