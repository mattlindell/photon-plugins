import re
import unittest

import check


class FindingsTest(unittest.TestCase):
    def test_every_finding_names_a_real_check(self) -> None:
        names = {(c.prop, c.env) for c in check.CHECKS}
        for key in check.FINDINGS:
            self.assertIn(key, names)

    def test_every_finding_is_documented(self) -> None:
        skill = (check.MODEL.parent.parent / "SKILL.md").read_text(encoding="utf-8")
        for finding in set(check.FINDINGS.values()):
            self.assertRegex(skill, rf"\*\*{finding}\. ")

    def test_every_checked_property_is_defined_in_the_model(self) -> None:
        model = check.MODEL.read_text(encoding="utf-8")
        for c in check.CHECKS:
            self.assertRegex(model, rf"(?m)^{re.escape(c.prop)} ==")


class RenderCfgTest(unittest.TestCase):
    def test_invariant_check_uses_constraint_and_symmetry(self) -> None:
        cfg = check.render_cfg(check.Check("SlotBound", "lock-goes-stale"))
        self.assertIn("SPECIFICATION Spec\n", cfg)
        self.assertIn("INVARIANT SlotBound\n", cfg)
        self.assertIn("LockGoesStale = TRUE", cfg)
        self.assertIn("SYMMETRY Symmetry", cfg)

    def test_liveness_check_uses_fair_spec_without_symmetry(self) -> None:
        cfg = check.render_cfg(check.Check("DeadClaimRepaired", "ideal", liveness=True))
        self.assertIn("SPECIFICATION LiveSpec\n", cfg)
        self.assertIn("PROPERTY DeadClaimRepaired\n", cfg)
        self.assertNotIn("SYMMETRY", cfg)


class ParseResultTest(unittest.TestCase):
    def test_pass(self) -> None:
        out = "Model checking completed. No error has been found.\n"
        self.assertEqual(check.parse_result(out), check.PASS)

    def test_invariant_violation_names_the_property(self) -> None:
        out = "Error: Invariant SlotBound is violated.\nError: The behavior up to this point is:\n"
        self.assertEqual(check.parse_result(out), "SlotBound")

    def test_temporal_violation(self) -> None:
        out = "Error: Temporal properties were violated.\n"
        self.assertEqual(check.parse_result(out), "temporal")

    def test_deadlock_is_an_error_not_a_finding(self) -> None:
        self.assertTrue(check.parse_result("Error: Deadlock reached.\n").startswith("error:"))

    def test_expected_result_of_a_finding_is_its_property(self) -> None:
        c = check.Check("SlotBound", "slow-workers", "F2")
        self.assertEqual(c.expect, "SlotBound")


if __name__ == "__main__":
    unittest.main()
