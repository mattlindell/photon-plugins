---
name: architect
description: "Sketch types, signatures, and module structure before code, then stay in the loop while implementation fills in. Use for 'architect this', 'design this', or non-trivial work where jumping to code would lock in the wrong shape."
---

# Architect

Before writing code, trace every system the change touches, then sketch two different shapes for it (types, signatures, module boundaries) and pick the one where each piece of state has one owner, each task has one way to do it, and callers need to know least. Redesign instead of patching if workarounds repeat.

For a large or contested design, stop and name `/arena` as the step for the human to run instead of sketching alone. In an unattended run, that stop is a decision ticket for `ph-plan`, filed per `docs/agents/issue-tracker.md` with `closes: shape` in its body.

The same stop applies when the chosen shape commits to a one-way door the spec did not settle: a schema change or data migration, public API surface, data deletion, or an auth or billing boundary. Record it as a decision ticket for `ph-plan` rather than walking through it alone.

Before closing each implementation unit or handing its contract to the next worker, compare accepted deviations with the saved sketch and rationale. Once the owner or review process accepts a change, update the affected parts of the sketch and record who accepted it. Keep unaccepted changes and unresolved disagreements visible, and never edit the sketch merely to justify what was implemented.

Spawn no agents. The sketch is the parent's work.
