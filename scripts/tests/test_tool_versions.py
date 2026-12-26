"""Guards the rule in docs/standards/automation-standards.md: pin every tool we download."""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FLOATING = re.compile(r"@latest|:latest|:stable|releases/latest")


def files_that_download_tools() -> list[Path]:
    files = [ROOT / "Makefile", ROOT / ".mcp.json"]
    for folder in (".github", "scripts", "setup"):
        files += [p for p in (ROOT / folder).rglob("*") if p.suffix in {".yml", ".sh"}]
    return files


def test_no_tool_uses_a_moving_version():
    files = files_that_download_tools()
    assert len(files) > 10, "found almost no files, so this check would prove nothing"
    found = [f"{f.relative_to(ROOT)}:{n}" for f in files
             for n, line in enumerate(f.read_text().splitlines(), 1) if FLOATING.search(line)]
    assert found == [], f"pin these in scripts/tool-versions.env: {found}"
