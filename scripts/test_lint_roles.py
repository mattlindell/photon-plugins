from __future__ import annotations

import contextlib
import importlib.util
import io
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
_spec = importlib.util.spec_from_file_location(
    "lint_roles", Path(__file__).with_name("lint-roles.py")
)
assert _spec and _spec.loader
lint_roles = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(lint_roles)

DOC = "docs/agents/triage-labels.md"
SEED = "plugins/ph-plan/skills/setup-ph-plan/references/triage-labels.md"

CATEGORY = """## Category roles

| Category | Written as | Also read as |
| --- | --- | --- |
| `bug` | label `bug` | |
| `enhancement` | issue type `Story` | `feature` |
"""

CLAIM = """## Claim roles

| Claim role | Written as | Meaning |
| --- | --- | --- |
| `agent-claimed` | label `agent-claimed` | Claimed |
| `agent-working` | field "Agent Status" = Working | Building |
| `agent-stalled` | label `agent-stalled` | Stalled |
"""

CLEAN = f"""# Triage Labels

| Canonical role | Label | Meaning |
| --- | --- | --- |
| `needs-triage` | `needs-triage` | outside both sections |

{CATEGORY}
{CLAIM}"""


class LintRoles(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.root = Path(self._tmp.name)
        self.write(DOC, CLEAN)
        self.write(SEED, CLEAN)

    def write(self, rel: str, text: str) -> None:
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        _ = path.write_text(text, encoding="utf-8", newline="\n")

    def run_lint(self) -> tuple[int, str]:
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = lint_roles.main(["--root", str(self.root)])
        return code, out.getvalue()

    def assert_fails(self, where: str, rule: str, fragment: str) -> None:
        code, out = self.run_lint()
        self.assertEqual(code, 1, out)
        self.assertIn(where, out)
        self.assertIn(f"[{rule}]", out)
        self.assertIn(fragment, out)

    def test_valid_files_pass(self) -> None:
        code, out = self.run_lint()
        self.assertEqual(code, 0, out)

    def test_doc_without_claim_roles_passes(self) -> None:
        self.write(DOC, CATEGORY)
        code, out = self.run_lint()
        self.assertEqual(code, 0, out)

    def test_seed_without_claim_roles_fails(self) -> None:
        self.write(SEED, CATEGORY)
        self.assert_fails(SEED, "missing-section", "`## Claim roles`")

    def test_missing_bug_row_fails(self) -> None:
        self.write(DOC, CLEAN.replace("| `bug` | label `bug` | |\n", ""))
        self.assert_fails(DOC, "missing-role", "has no `bug` row")

    def test_extra_category_row_fails(self) -> None:
        extra = (
            "| `enhancement` | issue type `Story` | `feature` |\n| `chore` | label `chore` | |\n"
        )
        self.write(
            SEED, CLEAN.replace("| `enhancement` | issue type `Story` | `feature` |\n", extra)
        )
        self.assert_fails(SEED, "unknown-role", "`chore` is not a role in `## Category roles`")

    def test_duplicate_category_row_fails(self) -> None:
        self.write(DOC, CLEAN.replace("| `enhancement` | issue type", "| `bug` | issue type"))
        self.assert_fails(DOC, "duplicate-role", "has 2 `bug` rows")

    def test_written_as_neither_form_fails(self) -> None:
        self.write(DOC, CLEAN.replace("| `bug` | label `bug` |", "| `bug` | field Kind = Bug |"))
        self.assert_fails(f"{DOC}:11", "written-as", "`field Kind = Bug`")

    def test_written_as_without_name_fails(self) -> None:
        self.write(DOC, CLEAN.replace("| `bug` | label `bug` |", "| `bug` | label |"))
        self.assert_fails(DOC, "written-as", "`label`")

    def test_missing_category_section_fails(self) -> None:
        self.write(DOC, CLEAN.replace("## Category roles", "## Kinds of work"))
        self.assert_fails(DOC, "missing-section", "no `## Category roles` section")

    def test_category_table_in_fence_does_not_count(self) -> None:
        fenced = CATEGORY.replace("| Category", "```markdown\n| Category", 1) + "```\n"
        self.write(DOC, fenced)
        self.assert_fails(DOC, "missing-table", "`## Category roles` has no table")

    def test_malformed_claim_table_fails(self) -> None:
        self.write(SEED, CLEAN.replace("| Claim role | Written as | Meaning |", "| Role | Label |"))
        self.assert_fails(
            SEED, "columns", "Role | Label, expected Claim role | Written as | Meaning"
        )

    def test_claim_table_missing_row_fails(self) -> None:
        self.write(
            DOC, CLEAN.replace("| `agent-stalled` | label `agent-stalled` | Stalled |\n", "")
        )
        self.assert_fails(DOC, "missing-role", "`## Claim roles` has no `agent-stalled` row")

    def test_missing_seed_fails(self) -> None:
        (self.root / SEED).unlink()
        self.assert_fails(SEED, "missing-file", "file not found")


if __name__ == "__main__":
    _ = unittest.main()
