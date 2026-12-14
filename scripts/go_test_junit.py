#!/usr/bin/env python3
"""Turns `go test -json` output into a JUnit XML file, so Go results sit beside every other suite's.

Usage: python3 scripts/go_test_junit.py <go-test.json> <out.xml> <suite-name>

- Each leaf test (a test with no subtests, or a subtest) becomes one <testcase>.
- A package that failed without running any test (it didn't compile, or crashed before a test started)
  becomes an <error> case: the tests were blocked, not passed.
Only the Python standard library is used, so it runs anywhere Python 3 does.
"""
import json
import sys
from xml.etree import ElementTree as ET


def convert(events: list[dict], suite: str) -> ET.Element:
    tests: dict[tuple[str, str], dict] = {}
    pkg_result: dict[str, str] = {}
    pkg_output: dict[str, list[str]] = {}
    for e in events:
        pkg, name, action = e.get("Package", ""), e.get("Test"), e.get("Action")
        if name:
            t = tests.setdefault((pkg, name), {"status": "run", "output": [], "time": 0.0})
            if action in ("pass", "fail", "skip"):
                t["status"], t["time"] = action, float(e.get("Elapsed") or 0)
            elif action == "output":
                t["output"].append(e.get("Output", ""))
        else:
            if action in ("pass", "fail", "skip"):
                pkg_result[pkg] = action
            elif action == "output":
                pkg_output.setdefault(pkg, []).append(e.get("Output", ""))

    names = {k[1] for k in tests}
    leaves = {k: v for k, v in tests.items() if not any(n.startswith(k[1] + "/") for n in names)}

    root = ET.Element("testsuites", name=suite)
    ts = ET.SubElement(root, "testsuite", name=suite)
    counts = {"tests": 0, "failures": 0, "errors": 0, "skipped": 0}
    for (pkg, name), t in sorted(leaves.items()):
        case = ET.SubElement(ts, "testcase", classname=pkg, name=name, time=f'{t["time"]:.3f}')
        counts["tests"] += 1
        if t["status"] == "fail":
            ET.SubElement(case, "failure", message=_first_line(t["output"])).text = "".join(t["output"])
            counts["failures"] += 1
        elif t["status"] == "skip":
            ET.SubElement(case, "skipped")
            counts["skipped"] += 1
        elif t["status"] == "run":  # started but never finished: a crash or timeout
            ET.SubElement(case, "error", message="test did not finish (crash or timeout)").text = "".join(t["output"])
            counts["errors"] += 1

    tested_pkgs = {pkg for pkg, _ in tests}
    for pkg, result in sorted(pkg_result.items()):
        if result == "fail" and pkg not in tested_pkgs:
            case = ET.SubElement(ts, "testcase", classname=pkg, name="(package setup)", time="0")
            out = pkg_output.get(pkg, [])
            ET.SubElement(case, "error", message="package failed before any test ran: " + _first_line(out)).text = "".join(out)
            counts["tests"] += 1
            counts["errors"] += 1
    for k, v in counts.items():
        ts.set(k, str(v))
    return root


def _first_line(lines: list[str]) -> str:
    for line in lines:
        s = line.strip()
        if s and not s.startswith(("=== RUN", "--- FAIL", "=== PAUSE", "=== CONT", "# ", "FAIL", "ok ")):
            return s[:300]
    return "see output"


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print(__doc__)
        return 2
    src, out, suite = argv
    events = []
    with open(src, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if line.startswith("{"):
                try:
                    events.append(json.loads(line))
                except ValueError:
                    pass
    tree = ET.ElementTree(convert(events, suite))
    ET.indent(tree)
    tree.write(out, encoding="utf-8", xml_declaration=True)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
