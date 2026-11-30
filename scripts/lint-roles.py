#!/usr/bin/env python3
"""Check every triage-labels role table against its contract.

Usage:
    python scripts/lint-roles.py [--root PATH]

Category roles (ADR-0009): columns Category, Written as, and Also read as;
exactly one row each for `bug` and `enhancement`; every Written as value is
`label <name>` or `issue type <name>`.

Claim roles: columns Claim role, Written as, and Meaning; exactly one row each
for `agent-claimed`, `agent-working`, and `agent-stalled`.

This repo's docs/agents/triage-labels.md must carry Category roles, and its
Claim roles table, when present, must keep its shape. A repo with no Claim
roles section writes each role as a plain label. The setup-ph-plan
triage-labels.md seed must carry both.
Exits 1 on any problem, so it works as a pre-commit or CI gate.
"""

from __future__ import annotations

import argparse
import re
import sys
from collections import Counter
from collections.abc import Sequence
from pathlib import Path
from typing import NamedTuple

from _markdown import first_table, section


class RoleTable(NamedTuple):
    heading: str
    columns: tuple[str, str, str]
    roles: tuple[str, ...]
    written_as: re.Pattern[str] | None


class Target(NamedTuple):
    path: Path
    required: tuple[RoleTable, ...]
    optional: tuple[RoleTable, ...]


class Problem(NamedTuple):
    where: str
    rule: str
    message: str


CATEGORY = RoleTable(
    "## Category roles",
    ("Category", "Written as", "Also read as"),
    ("bug", "enhancement"),
    re.compile(r"(label|issue type) \S.*"),
)
CLAIM = RoleTable(
    "## Claim roles",
    ("Claim role", "Written as", "Meaning"),
    ("agent-claimed", "agent-working", "agent-stalled"),
    None,
)

TARGETS = (
    Target(Path("docs/agents/triage-labels.md"), (CATEGORY,), (CLAIM,)),
    Target(
        Path("plugins/ph-plan/skills/setup-ph-plan/references/triage-labels.md"),
        (CATEGORY, CLAIM),
        (),
    ),
)


def check_table(where: str, text: str, spec: RoleTable, required: bool) -> list[Problem]:
    body = section(text, spec.heading)
    if body is None:
        if required:
            return [Problem(where, "missing-section", f"no `{spec.heading}` section")]
        return []

    found = first_table(body)
    if found is None:
        return [Problem(where, "missing-table", f"`{spec.heading}` has no table")]
    header_line, header, rows = found

    if tuple(header) != spec.columns:
        return [
            Problem(
                f"{where}:{header_line}",
                "columns",
                f"`{spec.heading}` columns are {' | '.join(header)},"
                f" expected {' | '.join(spec.columns)}",
            )
        ]

    problems: list[Problem] = []
    for lineno, row in rows:
        role, written_as = [*row, "", ""][:2]
        at = f"{where}:{lineno}"
        if role not in spec.roles:
            problems.append(
                Problem(at, "unknown-role", f"`{role}` is not a role in `{spec.heading}`")
            )
        if spec.written_as and not spec.written_as.fullmatch(written_as.replace("`", "")):
            problems.append(
                Problem(
                    at,
                    "written-as",
                    f"`{role}` is written as `{written_as}`;"
                    " use `label <name>` or `issue type <name>`",
                )
            )

    counts = Counter(row[0] for _, row in rows)
    for role in spec.roles:
        if counts[role] == 0:
            problems.append(Problem(where, "missing-role", f"`{spec.heading}` has no `{role}` row"))
        elif counts[role] > 1:
            problems.append(
                Problem(
                    where, "duplicate-role", f"`{spec.heading}` has {counts[role]} `{role}` rows"
                )
            )
    return problems


def check(root: Path) -> list[Problem]:
    problems: list[Problem] = []
    for target in TARGETS:
        path = root / target.path
        where = target.path.as_posix()
        if not path.is_file():
            problems.append(Problem(where, "missing-file", "file not found"))
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        for spec in target.required:
            problems += check_table(where, text, spec, required=True)
        for spec in target.optional:
            problems += check_table(where, text, spec, required=False)
    return problems


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0] if __doc__ else None)
    _ = parser.add_argument("--root", type=Path, default=Path(), help="repository root")
    args = parser.parse_args(argv)
    root: Path = args.root

    problems = check(root)
    if problems:
        print(f"Triage role table problems ({len(problems)}):")
        for p in problems:
            print(f"  {p.where}  [{p.rule}] {p.message}")
        print("See docs/adr/0009-category-roles-are-declared-per-repo.md.")
        return 1

    print("Every triage role table matches its contract.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
