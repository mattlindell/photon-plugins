# ph-build

**Unattended implementation** — building what was decided, at a cost that tracks
what is still unknown. 38 skills, 24 principles, 19 playbooks, 3 agents.

Its counterpart, [`ph-plan`](../ph-plan/), is the hat you wear when deciding
*what* gets built. **Requires [`ph-lib`](../ph-lib/).**

Forked from [pstack-claude](https://github.com/michael-denyer/pstack-claude),
with six skills from [Matt Pocock's skills](https://github.com/mattpocock/skills)
— see [NOTICE.md](NOTICE.md).

## The problem this solves

pstack is excellent at rigor and has no concept of work that was *already
thought through*. Its only escape hatches key on task **triviality**; nothing
reads a spec and concludes the question is settled. So a fully specified feature
ran the `feature` playbook at 20–36 agents and burned a five-hour token
allotment on thinking a human had already done.

The fix is two mechanisms, not one:

1. **A rigor signal.** `ph-plan` writes which dimensions it closed; `dispatch`
   reads it and skips the phases that own them.
2. **A gate.** Expensive multi-agent work is off by default and turns on for
   one-way doors, not for uncertainty.

Caps bound the worst case. The gate makes the common case cheap. Both are
needed.

## The rigor signal

Every spec or ticket carries which of the four dimensions are closed:

```yaml
settled: [problem, shape, approach]
open: [verification]
```

| State | What `dispatch` does |
| --- | --- |
| All four settled | Build it. `scoped` tier, no panels, no exploration |
| Some settled | Skip the phases owning those dimensions |
| None settled | One bounded orientation pass, then proceed |
| No spec at all | Route to `ph-plan:intake` |

**A settled dimension is a decision already made.** Re-deriving one is the most
expensive mistake available here.

## The gate

`arena`, `interrogate`, and `swarm` are human-only, because each fans out across
several agents or models; the agent never fires them. They are for a **one-way
door**: a schema change, public API surface, irreversible data handling, auth,
or billing. When the spec has already settled the door, the agent builds. When
it hasn't, the agent stops, writes a decision ticket, and names the skill for
you to run, such as `/architect` or `/arena`.

Vague but reversible work just gets built — you course-correct on review, which
is cheaper than a panel.

## Tiers and caps

One strict effort ladder, no ties:

`scan` < `scoped` < `judgment` < `divergent` < `panel`

**Skills name tiers, never models.** The tier-to-model mapping is per-harness
and lives in the fan-out policy `/ph-build:setup-ph-build` writes — one file
holding tiers, per-skill caps, and per-playbook budgets, so "what will this cost
me" is one read rather than nine.

Rerun `/ph-build:setup-ph-build` after an upgrade that changes a cap. A policy
written before 2.5.0 still caps `how` on `scan` and lists `why` and `architect`
fan-out that no longer exists.

All four dimensions settled means `scoped`. Deep reasoning is wasted on work
whose thinking is done.

| Skill | Tier | Cap |
| --- | --- | --- |
| `arena` | `divergent` | 3 candidates + 1 judge |
| `interrogate` | `panel` | 3 adversaries |
| `swarm` | `scoped` | 6 workers |
| `how` | `judgment` | 1 explainer |
| `maintain-verification-skill` | `scan` | 5 readers |

`why` and `architect` spawn no agents, so they have no cap.

Per-skill caps do not bound nesting — one bug-fix run can spend an investigation
delegate, a build delegate, a reviewer, and a `how` explainer that a delegate
calls. That is what the **playbook budgets** are for.

## Entry points

**`dispatch`** is the router, and the `SessionStart` hook points at it. It reads
the rigor signal, applies the gate, and routes to one of 19 playbooks. Type
`/ph-build:dispatch` to enter it by hand; the `implement` agent enters the same
router when a connector hands over a ticket. Work that arrives as a bare tracker
reference passes through the **Implement a ticket** entry adapter first, which
resolves the ticket and picks the playbook.

One method, every entry point. The three surfaces above used to be three
documents that disagreed — see
[ADR-0003](../../docs/adr/0003-agents-are-connector-wrappers-not-method-holders.md).

Direct entry when the intent is specific: `how`, `why`, `tdd`, `babysit`.

The six expensive skills are **user-invoked only** — `arena`, `interrogate`,
`swarm`, `thermo-nuclear-review`,
`thermo-nuclear-code-quality-review`, `maintain-verification-skill`. Capability
kept; auto-invocation removed, because every upstream skill being
model-invocable is why the machinery fired unprompted.

`create-formal-verification-skill` and `maintain-formal-verification-skill` stay
model-invocable, as upstream has them. Neither fans out, so an unattended run can
reach for them when concurrency, retries, or a state machine come up, or when
verified code changed. The first leaves a project-local Formal verification
skill, named for the area it guards and never `verify`.

`correct` is user-invoked too. It runs when the operator says agents keep
repeating a mistake, and it rewrites the repo's guardrails to stop it.

`foreman` is user-invoked too, and a harness driver invokes it by typing
`/ph-build:foreman` on a schedule. It drains `ready-for-agent` tickets with
nobody watching: it reconciles live Claims on the tracker, claims new tickets
up to the free Worker slots, and hands each one to a top-level Worker session
that runs its own `dispatch`. See
[ADR-0005](../../docs/adr/0005-the-tracker-holds-the-claim.md) and
[the driver contract](skills/foreman/references/DRIVERS.md).

## Agents

Each one is a wrapper: it names the entry condition and points at the skill that
holds the method.

- `implement` — a ticket handed over with no further instruction; enters
  `dispatch`
- `code-review` — a PR or branch reviewed against repo standards and the
  originating spec
- `comment-sicko` — invoked by `no-comments`

## Autonomy

This plugin assumes **nobody is watching**. Reversible work proceeds without
asking; blocking to ask idles the run for nothing. That is the deliberate
inverse of `ph-plan:principle-block-on-the-human`, and both are correct in their
own harness.

The exception: an **unplanned one-way door**. An unattended agent that discovers
the work needs an architectural rebuild stops and flags it rather than
improvising through.

## Structure

```text
ph-build/
  .claude-plugin/plugin.json
  NOTICE.md                     — upstream attribution
  hooks/                        — SessionStart, points at dispatch
  agents/                       — implement, code-review, comment-sicko
  skills/
    dispatch/
      playbooks/                — 19, plus the implement-a-ticket entry adapter
      references/               — bugbot triage
      scripts/                  — watch-pr, worktree-audit
    foreman/
      references/               — DRIVERS.md, the driver contract
      scripts/                  — Kiro Crew driver
    <36 skills>
    principles/                 — 24 leaf skills
```

## Setup

Run `/ph-build:setup-ph-build` once per machine. It detects the harness,
proposes a tier-to-model mapping for you to confirm, and writes the fan-out
policy.
