"""Tests for the security gate and the local/CI parity check.

The security tests run the real `make security-code` recipe with stand-in scanners on PATH, so they prove the
Makefile's behaviour: a missing tool fails, and a scan that reports findings (or crashes) fails.
"""
import os
import shutil
import stat
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))

import check_parity  # noqa: E402

MAKE = shutil.which("make")
SYSTEM_PATH = "/usr/bin:/bin"


def stub(folder: Path, name: str, exit_code: int = 0, message: str = "") -> None:
    path = folder / name
    path.write_text(f"#!/bin/sh\necho '{message or name + ' ran'}'\nexit {exit_code}\n")
    path.chmod(path.stat().st_mode | stat.S_IEXEC)


def security_code(bin_dir: Path) -> subprocess.CompletedProcess:
    env = {**os.environ, "PATH": f"{bin_dir}:{SYSTEM_PATH}"}
    return subprocess.run([MAKE, "-s", "security-code"], cwd=ROOT, env=env, capture_output=True, text=True)


@pytest.fixture
def scanners(tmp_path):
    for tool in ("gitleaks", "semgrep", "trivy", "govulncheck"):
        stub(tmp_path, tool)
    return tmp_path


pytestmark = pytest.mark.skipif(MAKE is None, reason="make is not installed")


def test_all_scans_clean_passes(scanners):
    res = security_code(scanners)
    assert res.returncode == 0, res.stdout + res.stderr


def test_missing_govulncheck_fails_and_says_so(scanners):
    (scanners / "govulncheck").unlink()
    res = security_code(scanners)
    assert res.returncode != 0
    assert "MISSING: govulncheck" in res.stderr
    assert "skipped" not in (res.stdout + res.stderr).lower()


def test_govulncheck_findings_fail_the_check(scanners):
    stub(scanners, "govulncheck", exit_code=3, message="Vulnerability #1: GO-2026-0001")
    res = security_code(scanners)
    assert res.returncode != 0
    assert "GO-2026-0001" in res.stdout
    assert "This is not a pass" in res.stdout


def test_every_scanner_runs_even_after_one_fails(scanners):
    stub(scanners, "gitleaks", exit_code=1, message="leak found")
    res = security_code(scanners)
    assert res.returncode != 0
    for tool in ("semgrep", "trivy", "govulncheck"):
        assert f"{tool} ran" in res.stdout  # one failure doesn't hide the other scanners' results


def test_parity_finds_make_targets_in_ci_steps():
    assert check_parity.make_targets_in("make lint check-tooling") == {"lint", "check-tooling"}
    assert check_parity.make_targets_in('make browsers BROWSERS="x" WITH_DEPS=--with-deps') == set()
    assert check_parity.make_targets_in("adb install app.apk && make test-mobile") == {"test-mobile"}


def test_parity_reports_drift_both_ways():
    problems = check_parity.compare("test-pr", {"lint", "test-unit"}, {"lint", "test-api"}, set())
    assert "test-pr: CI runs `make test-api` but `make test-pr` does not" in problems
    assert "test-pr: `make test-pr` runs `test-unit` but CI does not" in problems


def test_repo_is_in_parity_today():
    assert check_parity.main() == 0
