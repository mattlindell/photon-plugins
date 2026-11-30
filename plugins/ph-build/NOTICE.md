# NOTICE

Most of `ph-build` derives from MIT-licensed upstream work. All upstream
copyright notices and license terms are preserved.

Forked from [pstack-claude](https://github.com/michael-denyer/pstack-claude) at
`a0a531f` (v0.9.27), Michael Denyer's port of
Lauren Tan's (poteto) Cursor `pstack` plus seven skills from Cursor's
`cursor-team-kit`. A further six skills derive from
[Matt Pocock's skills](https://github.com/mattpocock/skills).

This is a **hard fork**. We carry none of upstream's sync tooling
([ADR-0001](../../docs/adr/0001-fork-pstack-rather-than-depend-on-it.md));
we port upstream changes by hand at each sync review. Each upstream-derived file
carries a lineage state, defined in
[ADR-0004](../../docs/adr/0004-lineage-states-for-upstream-derived-skills.md):
**tracked** files are synced at each review, **derived** files keep their
lineage but are no longer synced. See [Lineage](#lineage). Each upstream's
current Pin is in [UPSTREAMS.md](../../UPSTREAMS.md).

## Upstream sources

**(c) 2026 Lauren Tan, MIT — [LICENSE-pstack](../../LICENSE-pstack)**

`architect`, `arena`, `babysit`, `benchmark-checklist`, `blast-radius`,
`correct`, `create-formal-verification-skill`, `create-verification-skill`,
`explain` (upstream `teach`), `figure-it-out`, `how`, `interrogate`,
`maintain-formal-verification-skill`, `maintain-verification-skill`, `no-comments`, `setup-ph-build` (upstream
`setup-pstack`), `show-me-your-work`, `swarm`, `typescript-best-practices`,
`why`, all 24 `principles/principle-*`, `agents/comment-sicko.md`, every file
under `skills/dispatch/playbooks/` except `implement-a-ticket.md`,
`skills/dispatch/references/bugbot-triage.md`, and `skills/dispatch/scripts/`.

**(c) 2026 Michael Denyer, MIT — [LICENSE-pstack](../../LICENSE-pstack)**

The pstack-claude port's own additions, carried alongside Lauren Tan's work:
the `babysit` skill, which upstream notes as independently authored by the port
rather than taken from Cursor's pstack; `skills/dispatch/references/merge-safety.md`;
and port-authored changes synced into the files above, including the `watch-pr`
and `worktree-audit` scripts under `skills/dispatch/scripts/` and the
`show-me-your-work` log script.

**(c) 2026 Matt Pocock, MIT — [LICENSE-pocock-skills](../../LICENSE-pocock-skills)**

`code-review`, `diagnosing-bugs`, `git-guardrails-claude-code`,
`setup-pre-commit`, `tdd`, and `wizard`. These came in through the old
`technical-director` plugin, whose skills were all taken from Pocock's
repository. `tdd` also absorbed upstream pstack's escape-hatch conditions.
`correct` merges in the categories from Pocock's `retro` skill: navigation
pointers, tool economy, information access, and no-ops.

**(c) 2026 Cursor, MIT — [LICENSE-cursor-team-kit](../../LICENSE-cursor-team-kit)**

`deslop`, `fix-ci`, `fix-merge-conflicts`, `get-pr-comments`,
`make-pr-easy-to-review`, `thermo-nuclear-code-quality-review`.
`thermo-nuclear-review` comes from Cursor's `thermos` plugin, whose MIT license
text is identical to `cursor-team-kit`'s.

## Lineage

Each table's heading is the upstream's name in `upstreams.json`. Upstream paths
are relative to each upstream repository's root. Every pstack-claude path sits
under `plugins/pstack/`, shortened to `…/` below.

### pstack-claude

| Here | Upstream | State |
| --- | --- | --- |
| `skills/architect/` | `…/skills/architect/` | tracked |
| `skills/arena/` | `…/skills/arena/` | tracked |
| `skills/babysit/` | `…/skills/babysit/` | tracked |
| `skills/benchmark-checklist/` | `…/skills/benchmark-checklist/` | tracked |
| `skills/blast-radius/` | `…/skills/blast-radius/` | tracked |
| `skills/correct/` | `…/skills/correct/` | tracked |
| `skills/create-formal-verification-skill/` | `…/skills/create-formal-verification-skill/` | tracked |
| `skills/create-verification-skill/` | `…/skills/create-verification-skill/` | tracked |
| `skills/deslop/` | `…/skills/deslop/` | tracked |
| `skills/explain/` | `…/skills/teach/` | tracked |
| `skills/figure-it-out/` | `…/skills/figure-it-out/` | tracked |
| `skills/fix-ci/` | `…/skills/fix-ci/` | tracked |
| `skills/fix-merge-conflicts/` | `…/skills/fix-merge-conflicts/` | tracked |
| `skills/get-pr-comments/` | `…/skills/get-pr-comments/` | tracked |
| `skills/how/` | `…/skills/how/` | tracked |
| `skills/interrogate/` | `…/skills/interrogate/` | tracked |
| `skills/maintain-formal-verification-skill/` | `…/skills/maintain-formal-verification-skill/` | tracked |
| `skills/maintain-verification-skill/` | `…/skills/maintain-verification-skill/` | tracked |
| `skills/make-pr-easy-to-review/` | `…/skills/make-pr-easy-to-review/` | tracked |
| `skills/no-comments/` | `…/skills/no-comments/` | tracked |
| `skills/setup-ph-build/` | `…/skills/setup-pstack/` | **derived**, forked from `a0a531f` |
| `skills/show-me-your-work/` | `…/skills/show-me-your-work/` | tracked |
| `skills/swarm/` | `…/skills/swarm/` | tracked |
| `skills/tdd/` (escape-hatch conditions only) | `…/skills/tdd/` | **derived**, forked from `a0a531f` |
| `skills/thermo-nuclear-code-quality-review/` | `…/skills/thermo-nuclear-code-quality-review/` | tracked |
| `skills/thermo-nuclear-review/` | `…/skills/thermo-nuclear-review/` | tracked |
| `skills/typescript-best-practices/` | `…/skills/typescript-best-practices/` | tracked |
| `skills/why/` | `…/skills/why/` | tracked |
| `skills/principles/principle-*/` (all 24) | `…/skills/principle-*/` | tracked |
| `skills/dispatch/playbooks/` (all but `implement-a-ticket.md`) | `…/skills/poteto-mode/playbooks/` | tracked |
| `skills/dispatch/references/` | `…/skills/poteto-mode/references/` | tracked |
| `skills/dispatch/scripts/` | `…/skills/poteto-mode/scripts/` | tracked |
| `agents/comment-sicko.md` | `…/agents/comment-sicko.md` | tracked |

`setup-ph-build` is derived because its tier ladder, caps, and policy file
replace upstream's `models.json` generator, so upstream's model-policy changes
cannot apply to it. `dispatch/SKILL.md` is own work: it replaces upstream's
`poteto-mode/SKILL.md` outright, while the playbooks, references, and scripts
under it stay tracked against `poteto-mode`'s.

### pocock-skills

Matt Pocock's skills.

| Here | Upstream | State |
| --- | --- | --- |
| `skills/code-review/` | `skills/engineering/code-review/` | tracked |
| `skills/correct/` (`retro` categories only) | `skills/engineering/retro/` | tracked |
| `skills/diagnosing-bugs/` | `skills/engineering/diagnosing-bugs/` | tracked |
| `skills/git-guardrails-claude-code/` | `skills/misc/git-guardrails-claude-code/` | tracked |
| `skills/setup-pre-commit/` | `skills/misc/setup-pre-commit/` | tracked |
| `skills/tdd/` | `skills/engineering/tdd/` | tracked |
| `skills/wizard/` | `skills/engineering/wizard/` | tracked |

`tdd` and `correct` each carry both lineages, so each appears in both tables.

## Own work

**(c) 2026 Matt Lindell, MIT.** `skills/dispatch/SKILL.md` (new — replaces
upstream's `poteto-mode` router), `skills/dispatch/playbooks/implement-a-ticket.md`,
`claude-md`, `commit`, `worktree`, `agents/implement.md`,
`foreman` (including its Kiro Crew driver), `agents/code-review.md`, and
`hooks/session-start-context.md`.

## Modifications

Per the MIT license, modifications are permitted. This fork is editorial, not
mechanical — the changes below are the point of forking rather than depending.

**Cost model.** Upstream has no mechanism that lowers rigor because work is
already specified; its only escape hatches key on task *triviality*. This fork
adds one:

- `dispatch` reads a `settled:` block before anything else and skips the phases
  owning already-closed dimensions.
- Expensive multi-agent work is gated behind **one-way doors** rather than
  running unconditionally.
- Every fan-out skill gained a **hard cap** it did not have. `swarm` had no
  default and no ceiling; `arena`'s invitation to "spawn more" is removed;
  `interrogate` runs three adversaries where upstream runs four;
  `maintain-verification-skill` capped at five readers.
- `opening-a-pr` ran `interrogate` plus `/deslop` plus `/no-comments` on the tail
  of *every* playbook — a flat four agents per run. `interrogate` is now
  conditional on a one-way door.
- `feature` step 4's mandatory delegation ("no skip-with-reason escape") is now
  conditional on size and on one-way doors.
- `show-me-your-work` spawned a cross-model reviewer every run; now conditional.
- `architect` keeps upstream's short brief but stops at a one-way door the spec
  left open and files a decision ticket. For a large or contested design it
  names `/arena` for the human to run, where upstream runs `arena` itself.
- `interrogate` keeps its adversaries on the `panel` tier, three distinct model
  families. Proof by run filters what they report; cross-family diversity widens
  what they find. Upstream states the intent through its `in-your-own-words`
  skill, which this fork does not carry, so the skill states it inline.
- `why` names the project's issue tracker as part of the record it reads,
  beside commits and PR discussions.

**Model policy.** Upstream stamps Claude model slugs into skill bodies from a
`models.json` via a generator. Both are dropped. Skills now name a **tier** on a
strict ladder (`scan` < `scoped` < `judgment` < `divergent` < `panel`); the
tier-to-model mapping is per-harness and written by `setup-ph-build`, which also
holds the caps and per-playbook budgets. No model identifier appears in any
skill body.

**Dropped.** `poteto-mode` (rewritten as `dispatch`), the `poteto-agent` agent,
and four playbooks whose cost is unbounded by design: `orchestrate` ("dozens to
hundreds of subagents"), `autopilot-full`, `autopilot-stack`, and
`multi-phase-plan` (13 swarm lanes per PR head, and it duplicates
`ph-plan:scout`). Upstream's `tdd` merged into this fork's `tdd`. Codex
platform-mapping pointers and the `.codex-plugin` build are not carried.

**Not carried: `statechart`.** `create-formal-verification-skill` told the
generated skill to read TLA+ results with upstream's `statechart` skill, which
this fork does not carry. That paragraph is replaced by one instruction: read
TLC's counterexample trace, which is already the shortest path, and describe it
as steps in the code's words, noting that a run reports only the first rule it
finds broken.

**Invocation.** Every upstream skill was model-invocable, which is why the
machinery fired unprompted. `arena`, `interrogate`, `swarm`,
`thermo-nuclear-review`, `thermo-nuclear-code-quality-review`, and
`maintain-verification-skill` are now user-invoked only, as is `correct`.
Capability retained; auto-invocation removed. `thermo-nuclear-review` runs
inline; upstream's `thermo-nuclear-review-subagent` agent is not carried.
Fan-out is a sufficient reason for human-only Reach
([ADR-0008](../../docs/adr/0008-human-only-reach-gates-fan-out.md)), so
`architect`, which no longer fans out, is model-invocable again.

**Cross-plugin.** References to skills that moved to `ph-lib` are namespaced.
References into `ph-plan` are optional with a defined fallback, so `ph-build`
runs standalone.

**Layout.** Companion files that upstream keeps beside `SKILL.md` live in each
skill's `references/` directory here, under their upstream filenames. In `tdd`
that is `tests.md` and `mocking.md`. Port upstream changes to them at the new
path.
