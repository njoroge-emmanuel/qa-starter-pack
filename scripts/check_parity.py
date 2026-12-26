#!/usr/bin/env python3
"""Checks that local commands and GitHub Actions run exactly the same checks.

    make test-pr       must equal  the make targets .github/workflows/pipeline.yml runs on a pull request
    make test-nightly  must equal  the make targets .github/workflows/nightly.yml always runs

It also checks that every workflow test step calls `make` (one definition of each check, used both locally
and in CI), apart from the setup steps listed in ALLOWED_RAW.

Jobs switched on by a repository variable (if: vars.ENABLE_...) are optional: they are listed, not required
in the local bundle, because they need a device build or an API key. Run: make check-tooling
"""
import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
SETUP_TARGETS = {"install", "browsers"}
# Steps that may run commands directly, because they install tools or prepare files rather than test anything.
ALLOWED_RAW = re.compile(r"^\s*(\. scripts/tool-versions\.env|go install|pip install|wget |echo |curl |unzip |sudo |cp |\{|\}|git |gh |mv |xcrun |DEVICE=|mkdir )")
MAKE_CALL = re.compile(r"\bmake\s+((?:[a-z0-9-]+\s*)+)")


def make_prereqs(target: str) -> set[str]:
    text = (ROOT / "Makefile").read_text()
    m = re.search(rf"^{re.escape(target)}:(?!\s*[A-Z_]+\s*=)([^#\n]*)", text, re.M)
    if not m:
        raise SystemExit(f"Makefile has no target {target}")
    return set(m.group(1).split())


def make_targets_in(run: str) -> set[str]:
    found = set()
    for m in MAKE_CALL.finditer(run):
        found |= {t for t in m.group(1).split() if not t.startswith("-") and "=" not in t}
    return found - SETUP_TARGETS


def workflow_targets(path: str, event: str) -> tuple[set[str], set[str], list[str]]:
    """Returns (required targets, optional targets, test steps that don't use make)."""
    wf = yaml.safe_load((ROOT / path).read_text())
    required, optional, raw = set(), set(), []
    for job_id, job in wf["jobs"].items():
        job_if = str(job.get("if", ""))
        if job_id == "summary":  # reads the other jobs' results; runs no checks itself
            continue
        is_optional = "vars.ENABLE_" in job_if
        for step in job.get("steps", []):
            run = step.get("run")
            script = (step.get("with") or {}).get("script")
            body = run or script
            if not body:
                continue
            step_if = str(step.get("if", ""))
            if event == "pull_request" and "!= 'pull_request'" in step_if:
                continue
            if event != "pull_request" and "== 'pull_request'" in step_if:
                continue
            targets = make_targets_in(body)
            (optional if is_optional else required).update(targets)
            for line in body.splitlines():
                line = line.strip()
                if line and not targets and not ALLOWED_RAW.match(line):
                    raw.append(f"{path} › {job_id}: {line[:90]}")
    return required, optional, raw


def compare(name: str, local: set[str], ci: set[str], optional: set[str]) -> list[str]:
    problems = []
    for t in sorted(ci - local):
        problems.append(f"{name}: CI runs `make {t}` but `make {name}` does not")
    for t in sorted(local - ci):
        problems.append(f"{name}: `make {name}` runs `{t}` but CI does not")
    print(f"make {name:<13} = {' '.join(sorted(local))}")
    print(f"{'CI':<18} = {' '.join(sorted(ci))}" + (f"   (optional, switched on by variables: {' '.join(sorted(optional))})" if optional else ""))
    return problems


def main() -> int:
    problems = []
    pr_req, pr_opt, pr_raw = workflow_targets(".github/workflows/pipeline.yml", "pull_request")
    problems += compare("test-pr", make_prereqs("test-pr"), pr_req, pr_opt)
    nt_req, nt_opt, nt_raw = workflow_targets(".github/workflows/nightly.yml", "schedule")
    problems += compare("test-nightly", make_prereqs("test-nightly"), nt_req, nt_opt)
    problems += [f"test step doesn't use make (define it once in the Makefile): {r}" for r in pr_raw + nt_raw]
    if problems:
        print("\nLocal and CI checks DIFFER:")
        for p in problems:
            print(f"  - {p}")
        return 1
    print("\nLocal and CI checks match.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
