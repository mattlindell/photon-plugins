"""Model-check the Foreman Claim protocol with a pinned TLC.

Usage: python .claude/skills/foreman-claims/scripts/check.py [--only NAME ...] [--trace]

Runs every check in CHECKS, one TLC run each, and compares the result with the
recorded expectation. Exit 0 when every result matches, 1 on any mismatch, and
2 when Java or the TLC jar is unavailable.
"""

from __future__ import annotations

import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request
from dataclasses import dataclass
from pathlib import Path

TLC_VERSION = "1.7.4"
TLC_URL = f"https://github.com/tlaplus/tlaplus/releases/download/v{TLC_VERSION}/tla2tools.jar"
TLC_SHA256 = "936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88"

MODEL = Path(__file__).resolve().parent.parent / "model" / "ForemanClaims.tla"
CACHE = Path(os.environ.get("FOREMAN_CLAIMS_CACHE", Path.home() / ".cache" / "foreman-claims"))

ENVS: dict[str, dict[str, bool]] = {
    "ideal": {"ForemanCrashes": False, "LockGoesStale": False, "SlowWorkers": False},
    "foreman-crashes": {"ForemanCrashes": True, "LockGoesStale": False, "SlowWorkers": False},
    "lock-goes-stale": {"ForemanCrashes": False, "LockGoesStale": True, "SlowWorkers": False},
    "slow-workers": {"ForemanCrashes": False, "LockGoesStale": False, "SlowWorkers": True},
}

PASS = "pass"


@dataclass(frozen=True)
class Check:
    prop: str
    env: str
    finding: str | None = None  # the SKILL.md finding this check is expected to violate
    liveness: bool = False

    @property
    def name(self) -> str:
        return f"{self.prop}@{self.env}"

    @property
    def expect(self) -> str:
        return PASS if self.finding is None else ("temporal" if self.liveness else self.prop)


INVARIANTS = ("SlotBound", "OneWorkerPerTicket", "NoStrandedTicket", "LockReleasedByOwner")

# Checks that fail on the protocol as it stands, keyed to SKILL.md "Findings".
# When a finding is fixed, delete its entries here; the check must then pass.
FINDINGS: dict[tuple[str, str], str] = {
    ("NoStrandedTicket", "foreman-crashes"): "F1",
    ("OneWorkerPerTicket", "slow-workers"): "F2",
    ("SlotBound", "slow-workers"): "F2",
    ("NoStrandedTicket", "slow-workers"): "F2",
    ("OneWorkerPerTicket", "lock-goes-stale"): "F3",
    ("SlotBound", "lock-goes-stale"): "F3",
    ("NoStrandedTicket", "lock-goes-stale"): "F3",
    ("LockReleasedByOwner", "lock-goes-stale"): "F4",
}

CHECKS: list[Check] = [
    *(Check(prop, env, FINDINGS.get((prop, env))) for prop in INVARIANTS for env in ENVS),
    Check("DeadClaimRepaired", "ideal", liveness=True),
]


def render_cfg(check: Check) -> str:
    flags = "\n".join(f"    {k} = {'TRUE' if v else 'FALSE'}" for k, v in ENVS[check.env].items())
    head = f"""SPECIFICATION {"LiveSpec" if check.liveness else "Spec"}
CONSTANTS
    Tickets = {{t1, t2}}
    Runs = {{r1, r2}}
    MaxWorkers = 1
{flags}
"""
    if check.liveness:
        return head + f"PROPERTY {check.prop}\n"
    return head + f"INVARIANT {check.prop}\nCONSTRAINT Bounded\nSYMMETRY Symmetry\n"


def parse_result(output: str) -> str:
    """PASS, the violated property's name, or an 'error: ...' string."""
    if "Model checking completed. No error has been found." in output:
        return PASS
    if m := re.search(r"Error: Invariant (\w+) is violated", output):
        return m.group(1)
    if "Temporal properties were violated" in output:
        return "temporal"
    if "Deadlock reached" in output:
        return "error: deadlock (a modeling error, not a finding)"
    tail = [ln for ln in output.splitlines() if ln.strip()][-3:]
    return "error: " + " | ".join(tail)


def ensure_jar() -> Path:
    jar = CACHE / f"tla2tools-{TLC_VERSION}.jar"
    if not jar.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        print(f"downloading TLC {TLC_VERSION} -> {jar}", file=sys.stderr)
        with urllib.request.urlopen(TLC_URL) as resp:
            jar.write_bytes(resp.read())
    digest = hashlib.sha256(jar.read_bytes()).hexdigest()
    if digest != TLC_SHA256:
        jar.unlink()
        sys.exit(f"{jar}: sha256 {digest} does not match the pin; deleted it, rerun to fetch again")
    return jar


def run_check(java: str, jar: Path, check: Check) -> tuple[str, str]:
    # TLC resolves -config against the spec's directory, so run on a copy.
    with tempfile.TemporaryDirectory(prefix="foreman-claims-") as tmp:
        shutil.copy(MODEL, tmp)
        (Path(tmp) / "check.cfg").write_text(render_cfg(check), encoding="utf-8")
        proc = subprocess.run(
            [java, "-XX:+UseParallelGC", "-cp", str(jar), "tlc2.TLC",
             "-config", "check.cfg", "-metadir", "states",
             "-workers", "auto", "-difftrace", "-nowarning", MODEL.name],
            capture_output=True, text=True, cwd=tmp, check=False,
        )  # fmt: skip
    output = proc.stdout + proc.stderr
    return parse_result(output), output


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--only", nargs="+", metavar="NAME", help="run checks whose name contains NAME, e.g. @ideal"
    )
    parser.add_argument(
        "--trace", action="store_true", help="print TLC's output for each check that did not pass"
    )
    args = parser.parse_args()

    java = shutil.which("java")
    if java is None:
        print("java not found on PATH; TLC needs Java 11+ (see SKILL.md, Run it)", file=sys.stderr)
        return 2
    jar = ensure_jar()

    checks = [c for c in CHECKS if not args.only or any(o in c.name for o in args.only)]
    mismatches = 0
    for check in checks:
        got, output = run_check(java, jar, check)
        ok = got == check.expect
        mismatches += not ok
        verdict = "ok" if ok else "MISMATCH"
        expected = PASS if check.finding is None else f"{check.expect} ({check.finding})"
        print(f"{verdict:8} {check.name:40} expected {expected:26} got {got}", flush=True)
        if got != PASS and args.trace:
            print(output)
    print(f"\n{len(checks) - mismatches}/{len(checks)} checks match (TLC {TLC_VERSION})")
    return 1 if mismatches else 0


if __name__ == "__main__":
    sys.exit(main())
