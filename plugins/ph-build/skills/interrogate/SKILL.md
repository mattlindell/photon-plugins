---
name: interrogate
description: Adversaries from three model families try to break a change or design, and only findings proven by a run survive.
disable-model-invocation: true
---

# Interrogate

Adversaries try to break a change or a design. A finding survives only when a run proves it. Report the findings. Do not apply fixes.

## Frame

The scope is what the user names. Otherwise it is the branch diff from its merge base with the base branch, through the working tree. State the intent in one paragraph of your own words, from the user's message, the commits, and the PR description. Ask the user when the intent is unclear.

## Fan out

Run Phase A steps 3 and 4 and Phase B of the arena skill at `skills/arena/SKILL.md`, with four changes. Pick the adversaries per [Fan-out](#fan-out) in place of `arena runners`. Copy the scope's uncommitted changes into each worktree. Spawn each adversary as `general-purpose`. In place of the arena task and rationale, give each adversary the scope, the intent, and this brief:

> Break this change. Prove each finding with a run against the real code, such as a failing test, a repro script, or command output that shows the wrong behavior. For a design or plan, run a prototype or probe the current tree. Keep repros in your own worktree. Report each finding with a title, the exact command, the output it printed, and the output the intent requires. Leave out anything you did not run. That covers style, naming, structure, and risks that need a future change to matter. No findings is a valid result.

## Verify

Verify each finding per arena Phase F by rerunning its command. Keep a finding when the output shows the failure and the failure breaks the intent. Drop the rest. Merge findings that share a root cause.

Skip arena Phases C, D, and E. Adversaries find different failures, so the verdict keeps every verified finding, not one adversary's list.

## Output

- **Intent**: the restatement.
- **Adversaries**: one line each, naming its model.
- **Findings**: for each verified finding, the command, its output, how it breaks the intent, and the adversaries that found it. Say "no verified findings" when none survive.
- **Dropped**: for each adversary, the count of dropped findings and why.

## Fan-out

Caps are **ceilings, not targets**, and they are hard.

| Role | Tier | Cap |
| --- | --- | --- |
| Adversaries | `panel` | 3 |

Spawn one adversary per `panel` model, each from a different model family.
Diversity and proof do different jobs. Cross-family diversity widens what the
adversaries find, because models from one family share blind spots and miss the
same failures. Proof by run filters what they report, so a finding no run
reproduced never reaches the verdict. Neither replaces the other.

`panel` is the top rung of the effort ladder (`scan` < `scoped` < `judgment` <
`divergent` < `panel`) and the most expensive thing this plugin does. A tier
names a rung, never a model; the mapping is per-harness and lives in the
fan-out policy `/setup-ph-build` writes. With no policy file, use three
distinct model families at the highest tier available. When the harness offers
fewer than three families, say so in the Adversaries section.

If a model slug is rejected as unresolvable, pick the closest equivalent from
the same family that the `Agent` tool's error names, and note the substitution
in the Adversaries section. If a policy entry is `inherit-parent` or `auto`,
omit `model`.

Upstream runs four adversaries. Three is the ceiling here.
