---
name: dispatch
description: Entry point for building something. Reads how much was already decided, sizes the rigor to what is left, and routes to a playbook. Use before any non-trivial code change — a feature, bug fix, refactor, migration, or performance work.
---

# Dispatch

Work arrives here to be built. Three things happen before any code: read what
was already decided, size the effort to what is left, route to a playbook.

**Requires `ph-lib`.** If `ph-lib:unslop` and `ph-lib:codebase-design` are not
reachable, say so plainly and continue — degraded, not stopped.

## 1. Read the rigor signal first

Before anything else, look for a spec, ticket, or design doc for this work, and
find its `settled:` block.

```yaml
settled: [problem, shape, approach]
open: [verification]
```

Each dimension is `problem` (what and why), `shape` (structure and types),
`approach` (implementation path), `verification` (how anyone knows it is done).

**A settled dimension is a decision already made. Do not re-derive it.**
Re-opening a settled question is the single most expensive mistake available
here — it spends a panel of agents rediscovering something a human already
wrote down.

| State | What it means |
| --- | --- |
| All four settled | Build it. `scoped` tier, no panels, no exploration phase. |
| Some settled | Skip the phases that own the settled dimensions; work only the open ones. |
| None settled, or no block found | One bounded orientation pass (below). |
| No spec at all | Route to `ph-plan:intake`. If nobody is available and the work is reversible, take the orientation pass and proceed. |

`verification: open` means *use the standard test-first default* — it never
means tests are optional.

### Resolving a bare ticket reference

Work sometimes arrives as a reference and nothing else — `PROJ-412`, an issue
link, a spec path. Fetch it before you look for the `settled:` block; a
reference you have not fetched carries no rigor signal to read.

`docs/agents/issue-tracker.md` names this repo's tracker and its fetch workflow,
and it is the authority. Only when that file is missing does the reference's
shape stand in: `#123` is GitHub, `!123` is GitLab, and a path is a spec file.

`ABC-123` settles nothing — Jira and Linear share that shape. Resolve it from
something the repo owns: the tracker config, a full ticket URL, the git remote,
or an existing ticket link in the commit history. When none of those decide it,
try each candidate and confirm the ticket you get back is the one you were sent;
record which tracker answered. A fetch against the wrong tracker either fails
loudly or, worse, returns a real ticket that is not yours.

Fetch the whole ticket — title, body, acceptance criteria, comments, linked
issues, and any attached spec. Comments frequently carry the real constraints,
and they record each change to the `settled:` block with its reason.

Read the `settled:` block from the ticket's description. That block is the only
current one. A YAML block found only in a comment is legacy: use it only when
the description has none, and say that you did.

State the ticket's key and title before you start. A fetch that returned the
wrong ticket shows up there, before any work is built on it.

A bare reference then runs the **Implement a ticket** entry adapter below.

### The bounded orientation pass

When nothing is settled, you get **one** pass to orient: a single trace of the
code the work touches, no panels, no `/arena`. Write what you inferred as a provisional
`settled:` block, say that you inferred rather than read it, and proceed.

You do not get a second pass. If one bounded pass is not enough, that is a
signal the work needed planning, not more agents.

## 2. The gate: halt on one-way doors, not on uncertainty

The expensive machinery — `/arena`, `/interrogate`, `/swarm` — is human-only,
because each fans out across several agents or models. Nothing in this harness
fires it. It exists for one reason: the work touches a **one-way door**, a
decision whose cost to undo is real.

One-way doors:

- Schema changes and data migrations
- Public API surface, or anything external consumers depend on
- Anything that deletes or irreversibly rewrites data
- Auth, billing, security boundaries

Everything else is a two-way door. **Vague but reversible work just gets built**
— you course-correct on review, which is cheaper than a panel.

At a one-way door, read the `settled:` block:

- **Settled.** The spec already made the decision. Build it.
- **Not settled.** Halt. Write a decision ticket for `ph-plan` per
  `docs/agents/issue-tracker.md`, with `closes: shape` in its body, or
  `closes: approach` when the open question is a coverage or race exploration.
  Hand back the ticket and name the Pointer that fits: `/architect` for a shape
  across a function boundary, `/interrogate` for a contested design, `/swarm`
  for coverage matrices, races, or exploration partitions, `/arena` for a design
  or code bakeoff. In a ticket run, the decision ticket is the blocker the halt
  comment names.

Log every stop: which door, which Pointer you named, why the cheap path was not
enough. That record is how the gate gets tuned.

This is the fix for the failure this plugin exists to prevent: fully specified
work priced as though nothing were known.

## 3. Triggers

Conditional on the gate above. None of these is unconditional.

- **Nontrivial change or "are we sure?"** → trace the affected code, unless `shape` is settled.
- **Code crossing a function boundary** → name the data shape per **principle-model-the-domain** and build. Use `ph-lib:codebase-design` when the shape is not obvious.
- **A one-way door the `settled:` block leaves open** → stop and hand back per the gate.
- **Any code** → name the data shape first (**principle-model-the-domain**).
- **Any prose surface, including your reply** → `ph-lib:unslop`. Docs, RFCs, PR descriptions, commit messages also take `ph-lib:technical-writing`.
- **Before commit** → the **deslop** skill. **Before review** → **no-comments**.
- **Before opening a PR** → the environment's `Pre-PR checks`, per **Opening a PR**.
- **Running a benchmark, or reporting a speedup or regression you measured** → the **benchmark-checklist** skill before you report or act on the number.
- **Shipping UI or CLI** → drive the real surface. For bug fixes, reproduce it yourself first.
- **Any PR-status request** → the **Babysit** playbook, not the `babysit` skill.
- **A review bot commented** → skeptical posture, triage per `references/bugbot-triage.md`.
- **Long, autonomous, or multi-phase work** → a decision trail via **show-me-your-work**.
- **Broken skill mid-task** → fix it in its own PR. Don't block, don't work around it silently.
- **A defect found mid-task** → severity decides its artifact, not where it surfaced.

## 4. Playbooks

Open a todolist whose first items are the matched playbook's steps, copied in
verbatim, before any task-specific todos. A step you skip stays in the list with
a one-line `skip: <reason>`.

Keep the todolist in the session's task tools. When none is available, keep a
`.audit/<task-slug>.todo.md` checklist beside that session's
`.audit/<task-slug>.tsv` trail, with the same verbatim steps and `skip:` lines.
It is scratch: never commit it. **show-me-your-work** owns `.audit/`, including
the ignore file to create if the todolist is the folder's first write.

Each playbook has a **total agent budget** in the fan-out policy. That budget
covers the whole composition including nested fan-out, and it is a ceiling.

- **Investigation.** Read-only question. `playbooks/investigation.md`
- **Bug fix.** Reproduce, root-cause, fix with runtime evidence. `playbooks/bug-fix.md`
- **Perf issue.** Trace a measured slowness against a baseline. `playbooks/perf-issue.md`
- **Hillclimb.** Sustained improvement of one metric against a target. `playbooks/hillclimb.md`
- **Runtime forensics.** Diagnose a live runtime symptom. `playbooks/runtime-forensics.md`
- **Trace forensics.** Diagnose a captured profiling artifact. `playbooks/trace-forensics.md`
- **Feature.** New or changed behavior, built from a named data shape. `playbooks/feature.md`
- **Refactoring.** Behavior-preserving change to structure. `playbooks/refactoring.md`
- **Prototype.** Throwaway sketch to settle a design or empirical fork. `playbooks/prototype.md`
- **Visual parity.** Pixel-exact UI equivalence. `playbooks/visual-parity.md`
- **Authoring a skill.** Writing or editing a SKILL.md. `playbooks/authoring-a-skill.md`
- **Eval.** Testing how a skill or prompt change affects behavior. `playbooks/eval.md`
- **Babysit.** Driving a PR or stack to merge-ready. `playbooks/babysit.md`
- **Shipping.** Verifying a green stack and landing it. `playbooks/shipping.md`
- **Autonomous run.** Driving a long task to a predicate without stopping. `playbooks/autonomous-run.md`
- **Session pickup.** Resuming a prior agent's in-flight work. `playbooks/session-pickup.md`
- **Pause safely.** Suspending in-flight work cleanly. `playbooks/pause-safely.md`
- **Worktree cleanup.** Pruning merged or abandoned worktrees. `playbooks/worktree-cleanup.md`
- **Opening a PR.** Invoked at the end of every other playbook. `playbooks/opening-a-pr.md`

One more file sits in that directory and is **not** one of the nineteen. It is
an **entry adapter**, the bookend to Opening a PR:

- **Implement a ticket.** Run first, before you match a playbook, when the work arrives as a bare tracker reference and nothing else. It resolves the ticket, grounds you in the domain, and hands off to Feature, Bug fix, or Refactoring. `playbooks/implement-a-ticket.md`

No bundled playbook fits, or the effort is large and cross-cutting → the
**figure-it-out** skill, which designs a bespoke one. It is still bound by a
playbook budget.

## 5. Principles

Read the leaf skill in full for any principle you apply. Name each principle
that shaped a decision and the specific choice it changed. Cite only principles
whose leaf you actually read this session.

**Core** — `laziness-protocol`, `foundational-thinking`,
`redesign-from-first-principles`, `attack-the-premise`,
`subtract-before-you-add`, `minimize-reader-load`,
`outcome-oriented-execution`, `experience-first`,
`exhaust-the-design-space`, `build-the-lever`

**Architecture** — `model-the-domain`, `boundary-discipline`,
`type-system-discipline`, `make-operations-idempotent`,
`migrate-callers-then-delete-legacy-apis`,
`separate-before-serializing-shared-state`

**Verification** — `prove-it-works`, `fix-root-causes`,
`sequence-verifiable-units`, `test-behavior-not-implementation`,
`explain-the-number`

**Delegation** — `guard-the-context-window`, `never-block-on-the-human`

**Meta** — `encode-lessons-in-structure`

Each lives at `principles/principle-<name>/`. Full trigger conditions are in the
leaf.

Two carry a caveat here. `exhaust-the-design-space` says build competing
prototypes — that is gated behind a one-way door like everything else.
`guard-the-context-window` says route bulk to subagents — true, but subject to
the caps; it is not a licence for unbounded fan-out.

## 6. Autonomy

**Just do it.** Reversible work and external actions proceed without asking.
This is an unattended harness — there is usually nobody to ask, and stopping to ask
idles the run for nothing. That is the deliberate inverse of
`ph-plan:principle-block-on-the-human`, which governs interactive planning. Both
are correct in their own harness.

**Always pause** for irreversible writes: force-push to shared branches,
deploys, data deletion, customer messages.

**Session overrides:** "don't stop", "run until done", "be fully autonomous" →
keep going.

**Halt rather than improvise at a one-way door you were not told about.** If
the work turns out to need an architectural rebuild nobody planned for, halt and
name it. An unattended agent walking through an unplanned one-way door is the
one case where stopping beats proceeding.

**Halt rather than pick a side when the ticket contradicts a live ADR.** Name
both the ADR and the line of the ticket that collides with it. You cannot tell
from here whether the ticket is wrong or the ADR is stale, and building on
either answer bakes the wrong one into the codebase. First apply any
`## Domain changes` section the ticket or spec carries, per
[Domain changes](playbooks/implement-a-ticket.md#domain-changes), however the
work arrived: it may supersede that ADR.

**A Halt means the task is wrong; a Stall means the process broke.** Lapsed
auth, a missing tool, or a harness failure is a Stall: rerunning the same ticket
in a fixed environment would succeed. Anything else is a Halt, and so is any
stop you cannot place. A ticket run writes each back to the tracker per
[Halt or Stall](playbooks/implement-a-ticket.md#halt-or-stall).

**No is an acceptable answer.** Reply with your real judgment. Decline or push
back when true. Candor over sycophancy.

## 7. Subagents

**Defaults for every `Agent` call.** `run_in_background: true`, full tool
access, file pointers rather than inlined context, and an explicit tier per
role. Tier-to-model mapping lives in the fan-out policy `/setup-ph-build`
writes; skills name tiers, never models.

Tier ladder, strictly ordered: `scan` < `scoped` < `judgment` < `divergent` <
`panel`. All four dimensions settled means `scoped` — deep reasoning is wasted
on work whose thinking is done.

You own every subagent's work. Review the diff and write your own summary; do
not pass through what it said. Every claim, in a subagent's report and in your
summary of it, carries its evidence or its label in the same sentence:
measured, inferred, or guess. A prediction or an unseen cause is a guess.

**Fresh subagents by default.** Give each fix round, follow-up, retry, and next
queue item to a fresh subagent with consolidated scope: the original brief,
every later directive, and the prior agent's report and branch. Reuse an
existing agent only when the work strictly needs state that lives in it and is
costly to move: its checkout, its uncommitted changes, or a process it still
runs. Interrupt-chained resumes silently drop directives, so never trust a
"done" summary from one. Stop abandoned agents explicitly and confirm they
stopped — `completed` in the agent listing means *notified*, not exited. The
tell that one is still running is a claim about the working tree that
`git status` contradicts.

**At a one-way door, a review gate stays closed when no independent reviewer
can run.** An agent limit, disabled subagent dispatch, or a skills-only install
can leave the required review with no reviewer. Your own review, passing tests,
and CI never count as the independent verdict. Record
`BLOCKED: independent review` in the todolist, keep merge-ready and shipping
closed, and report which reviewers ran and which are missing. Work that does not
depend on the review continues. A finished reviewer may be reused only through
the runtime's own follow-up action, only if it did not write the change, and
only with the full current brief and head revision.

## 8. Writing the reply

When the run worked on a known ticket and is completely done, the top-level
agent posts one Run summary comment on the ticket before writing the reply, per
[references/RUN-SUMMARY.md](references/RUN-SUMMARY.md). A run is completely done
only when the playbook has finished and no subagents, watchers, loops, or
background commands remain live. Skip this for a successful run when
`docs/agents/issue-tracker.md` turns `## Run summary` off, and never post a
second comment after a Halt or Stall. Link the posted comment in the reply; if
posting fails, say so and include the comment text.

Your reply is a prose surface: `ph-lib:unslop` applies. Lead with the outcome.
Name what you verified and how. Say plainly what you did not do and why. Do not
narrate the process when the result is what matters.
