# Context

Names for the concepts this repo's design discussions keep reaching for. If a
discussion needs a concept that isn't here, add it.

This file is the domain model: the concepts, how they relate, and where the
boundaries sit. It holds no implementation decisions — those live in
`docs/adr/`.

## Marketplace

This repo. A registry of plugins, owned by and built primarily for one person,
published so it can be pointed at rather than because it is a product. Coherence
is judged by whether it makes sense to its author, not to a stranger.
`docs/guide/` is the one deliberate exception. It is written for strangers,
meaning the teams adopting `ph-plan` and `ph-build`. It holds their canonical
training.

## Plugin

The unit of install and the unit of versioning. A user turns on a whole plugin,
never part of one, and everything inside it ships together. Two things belong in
the same plugin when they are one install decision.

## Hat

The role a person is wearing when they reach for a plugin. The chosen seam for
splitting the marketplace: one plugin per hat. A hat is a *who*, not a *when* —
splitting the same person's work into sequential phases produces two plugins that
are always installed together, which fails the definition of Plugin.

## Operator

The hat worn by someone changing live systems directly: cloud accounts, DNS and
CDN, TLS, mail delivery, hosting, and servers. Distinct from the developer hat,
which changes code in a repo that something else later deploys. The same person
often wears both, but the install decision is separate. Infrastructure-as-code
sits on the seam between the two hats. A SaaS tenant, such as a Microsoft 365
org, is a live system too, and an Operator may treat it as an Environment.

## Provider package

An MCP server, plugin, or skill set, usually published by the service's own
vendor, that gives an agent reach into one service. `ph-ops` recommends provider
packages and records which one each Environment uses. It never bundles or
requires one, so a user turns on only the reach they need. Distinct from a
method skill, which teaches how to change a kind of live system safely whatever
the provider.

## Method skill

A shipped `ph-ops` skill that teaches how to change one kind of live system
safely, such as a DNS cutover or a staged DMARC policy, whatever provider holds
it. It carries the method and none of an Environment's facts. A Runbook skill
applies method skills to one environment.

## Skill cluster

A set of skills that point at each other — preconditions, hand-offs, shared
vocabulary. A cluster is evidence about where a seam could go, but a cluster is
not automatically a plugin; clusters may span plugins.

## Reach

Which invokers can fire a skill: the model, the human, or both. Model-invocation
always includes the human, so the two states that matter are **agent-reachable** (a
description is present, and any skill can fire it) and **human-only**
(`disable-model-invocation: true`, and nothing but a typed command reaches it).
Human-only buys zero context load and spends cognitive load instead — the human
becomes the index that has to remember the skill exists.

Reach is a property of the skill, not of its procedure. A skill that belongs in a
pipeline another skill drives must be agent-reachable however interactive it is:
asking the human questions is not the same as needing the human to launch it.

## Handoff

One Skill cluster member naming another that the *agent* is expected to fire. A
Handoff into a human-only skill is a defect, and a silent one — the agent reaches
for a skill that is not there, with no error to say why. Written in backticks:
`` `define-done` ``.

## Pointer

One skill naming another that the *human* is expected to type. Correct prose about a
step outside the agent's reach, and indifferent to the target's Reach. Written with a
slash: `/setup-ph-build`.

A skill Pointer names a skill. It is not the *file* pointer that a `SKILL.md` uses to
reach an uppercase companion, nor the "context pointer" of `writing-for-agents`; both
of those name a document.

The spelling is the signal, the same way an uppercase filename means "reference
reached by a pointer". It is what makes a Handoff into a human-only skill
mechanically detectable rather than a matter of reading comprehension.

## Upstream

The two MIT sources this marketplace hard-forks from. Nothing syncs them
automatically: improvements arrive when someone reads their changelogs and ports
what fits at a Sync review, and `upstreams.json` records each upstream's Pin and
Sync log. Every upstream-derived skill carries a lineage state: Tracked,
Derived, or Own once no upstream text remains. Entries below that say "Upstream"
without qualification mean the pstack upstream; that is where those concepts
come from.

### pstack upstream

`pstack-claude`, Michael Denyer's port of Lauren Tan's (poteto) Cursor `pstack`
plus seven skills from Cursor's `cursor-team-kit`. The source of `ph-build` and
seven `ph-lib` skills. Anything taken from it carries three copyright lineages
that must travel with it: Lauren Tan, Cursor, and Michael Denyer for
port-authored work.

### Pocock upstream

Matt Pocock's `skills` repo. The source of `ph-plan` and of several
`ph-build` and `ph-lib` skills, among them `tdd`, `diagnosing-bugs`, `wizard`,
`codebase-design`, and `writing-for-agents`. Its domain doc is
named `GLOSSARY.md`; ours stays `CONTEXT.md` deliberately.

### Tracked

A lineage state: a skill whose upstream changes are still ported into it, by
hand, at each sync review. Not the automatic sync tooling ADR-0001 rejected.

### Derived

A lineage state: a skill that keeps its upstream lineage and its upstream
copyright, but is no longer synced.

### Pin

The upstream commit a Sync review has read through, one per upstream, held in
`upstreams.json` and shown in `UPSTREAMS.md`. It means *reviewed*, not
*applied*: a port deferred out of the review is recorded as owed in the Sync
log, and the Pin moves past it anyway. Tracked skills inherit it; a NOTICE does
not restate it. Distinct from a Derived skill's "forked from" SHA, which is
per-skill and stays in its NOTICE row.

### Sync review

One pass over an upstream's commits since its Pin: triage each change against
the Tracked paths, port what fits, apply demotions, then move the Pin. Run by the
repo-local `sync-upstream` skill. Every review appends a Sync log entry, even one
that ports nothing.

### Sync log

The append-only history of Sync reviews in `upstreams.json`: date, upstream,
from and to SHA, and an outcome for every Tracked skill (`ported`, `no-change`,
`diverged`, or `owed`). Entries rebuilt from git history may say `unrecorded`
where the history is silent. The Derived demotion rule (two consecutive skips)
is computed from it.

## Fan-out

A skill spending more than one agent or model on a single task — parallel
candidates, multi-model panels, worker swarms. Fan-out is how Upstream buys
confidence. It is also the dominant cost in a session.

## Proportional rigor

The property that effort spent executing a task tracks the uncertainty remaining
in that task. Work that arrived already specified, argued over, and written down
should cost less to execute than work that arrived vague. Its absence is the
defect being designed against: a fully-specified task consuming a full five-hour
token allotment because the executing skills could not tell that the thinking had
already happened.

## Planning front-end

The skills that run before anything is built — deciding whether a task is the
right task, sharpening it, and writing it down where an agent can pick it up.
Upstream has no equivalent; it begins at "here is a task, now be rigorous."

## Playbook

An Upstream unit larger than a skill: a named end-to-end procedure for a kind of
work (a feature, a bug fix, a migration) that sequences skills and decides how
much fan-out each step gets. Playbooks are where cost is actually committed.

## Agent wrapper

A file in a plugin's `agents/` directory. It exists so a third-party ACP
connector can trigger a Skill automatically, and it holds no method of its own —
it names the entry condition and points at the skill or Playbook that does the
work. `ph-build/agents/code-review.md` is the reference shape. A wrapper that
starts carrying its own process has drifted, and the drift shows up as the same
work being done differently depending on which entry point reached it.

## Non-negotiable

An Upstream trigger that fires unconditionally — a rule stated without an escape
hatch. The cost problem lives here rather than in any single skill: a rule with no
way to say "this step was already done" cannot be satisfied cheaply.

## Escape hatch

A stated condition under which a step may be skipped. Upstream's existing hatches
key on *triviality* — how small the task is. The missing hatch keys on
*specification* — how much of the thinking already happened. See Proportional
rigor.

## Rigor signal

The written marker that tells an executing skill how much uncertainty a task still
carries, so fan-out can scale to it. Produced by the Planning front-end, which is
the only part of the system that knows how much uncertainty it removed. Its
absence is why model tuning alone could not control cost.

On a ticket it is a single `settled:` block in the ticket's description. That
block is the one record of the ticket's Dimension state. See
[ADR-0010](docs/adr/0010-the-settled-block-has-one-home.md).

## Harness

Where an agent runs and whether a human is present. **Interactive** — a person is
in the loop, able to answer, and their judgment is the cheapest way to resolve
ambiguity. **Unattended** — nobody is there, so blocking to ask is a stall with no
payoff. The chosen seam between the two development plugins: planning is
interactive work, implementation is unattended work. Rules that look contradictory
across the two plugins are usually the same rule, correctly inverted for its
harness.

## Foreman

An Unattended run that decides *which* work gets built and never builds any
of it. Each run picks tickets already marked `ready-for-agent`, claims them,
and hands each one to a Worker. The Foreman never triages, grills, or writes
code. It sits downstream of triage and does not replace it.

## Worker

A top-level, Unattended session that a Foreman starts for exactly one claimed
ticket. It runs its own `dispatch` from the start, so it can fan out to
whatever subagents the playbook calls for. It is never a subagent of the
Foreman. A Worker started as a subagent could not spawn subagents of its own,
because nesting is not reliable across Harnesses.

## Claim

The record on a tracker ticket that a Foreman has taken it. A Claim is made of
three things: the assignee, the time the ticket entered the Work item
lifecycle's `start` status, and one Claim role. It lives only on the tracker,
never in local files (see [ADR-0005](docs/adr/0005-the-tracker-holds-the-claim.md)
and [ADR-0007](docs/adr/0007-the-work-item-lifecycle-is-declared-per-repo.md)).
Taking the role off the ticket releases the Claim.

## Claim role

The state a Claim is in. There are three: `agent-claimed` (the Foreman has the
ticket and no Worker has started), `agent-working` (a Worker has started), and
`agent-stalled` (the reaper gave up waiting). Each repo maps the roles in
`docs/agents/triage-labels.md`, the same way it maps the triage roles. A Claim
role is a sub-state of the `ready-for-agent` Agentic state and exists only
while a ticket carries it. A ticket leaves `ready-for-agent`, or returns to it,
only through triage, and loses its Claim role when it leaves.

## Ticket status

The tracker's own workflow status for a ticket, such as `Todo`, `In Progress`,
or `In Review`. Its names and transitions depend on the platform and the
team's workflow. The Work item lifecycle governs when an agent changes it.
Ticket status is one of three independent layers on a ticket, alongside the
Agentic state and the Claim role.

## Agentic state

The triage role a ticket carries: `needs-triage`, `needs-info`,
`ready-for-agent`, `ready-for-human`, or `wontfix`. It records who can act on
the ticket next, not how far the work has progressed. Each repo maps the roles
in `docs/agents/triage-labels.md`.

## Category role

The kind of work a ticket is: `bug` or `enhancement`, exactly one per triaged
ticket. Each repo maps the roles in `docs/agents/triage-labels.md`, written as
a label or an issue type. An issue type is one way to write a Category role,
not the role itself. A tracker value that maps to no role, such as
`documentation`, is an extra label, not a category. See
[ADR-0009](docs/adr/0009-category-roles-are-declared-per-repo.md).

## Halt

An Unattended ticket run stopping because something is wrong with the
*task*: a one-way door it was not told about, a collision with a live ADR, or
a ticket too big for one session. The run removes the Claim role, replaces
`ready-for-agent` with `needs-triage`, applies the Work item lifecycle's
`halt` action, comments once naming the blocker, and notifies. When the run
cannot tell a Halt from a Stall, it halts.

## Stall

An Unattended ticket run stopping because something is wrong with the *agent
process*: lapsed auth, a missing tool, or a harness failure. Rerunning the
same ticket in a fixed environment would succeed. The ticket keeps
`ready-for-agent`, its Ticket status, and its assignee, and takes the
`agent-stalled` Claim role, whether or not it was claimed. A run that reports
its own Stall also comments once and notifies. A reaped Claim reaches the same
state. A human clears it by removing `agent-stalled` and rerunning the ticket,
or by moving it back to To Do for the Foreman to claim again.

## Reconcile

The first step of every Foreman run. It reads each live Claim from the tracker
and repairs it before any new Claim is made. An orphaned Claim is requeued. A
stalled Claim is flagged and its Worker slot is freed. A Claim whose ticket
already has a PR, or has halted, is confirmed as released. Reconcile is what
lets a Foreman run after any crash and still reach the correct state.

## Work item lifecycle

The per-repo record of what happens to a ticket's status, and who does it, at
each event of an Unattended ticket run: `start`, `review requested`,
`PR merged`, and `halt`. It is a section of `docs/agents/issue-tracker.md` written by
`setup-ph-plan`. Every ticket run reads it, claimed or not, and so does the
Foreman. Each event's actor is `agent`, `automation`, or `none`. An agent never
performs or checks a transition whose actor is `automation`, because the
tracker already does it. A repo without the section falls back to In Progress
for a Claim and To Do for a claimed ticket's Halt, and gets no other status
moves.

## Middle-up planning

Planning that starts from ideas and works toward a gestalt — deciding what the
thing should be. Also covers planning for anything not software. This is the
product hat.

## Middle-down planning

Planning that starts from an agreed thing and works toward its specifics —
defining the details of something that will be coded. This is the development
planning hat. The boundary against Middle-up planning is direction of travel and
whether the subject is software, not altitude or formality.

## Library plugin

The one deliberate exception to "one plugin per hat": a plugin that is not a hat
at all, but shared material other plugins reference and require. It has no
audience of its own — nobody installs it because of the work they are doing, they
install it because something else needs it.

Being an exception is the point. A second library plugin, or a hat that starts
behaving like a library, means the seam has eroded rather than been extended.

## Primitive

Material in the Library plugin that another plugin's router actually references.
Primitives are the reason the dependency is hard.

## Operator tool

A skill the human invokes directly, belonging to no hat's workflow — it acts on
the conversation or on the agent system rather than on any work product. Shares
the Library plugin with Primitives but is not a dependency of anything.

## Assumed provenance

Work reaching `ph-build` is assumed to have come through `ph-plan`, even though
the two are separate Plugins with no hard dependency between them. `ph-build` may
therefore rely on what `ph-plan` leaves behind — `docs/agents/`, `CONTEXT.md`, a
Rigor signal on the ticket — without requiring that `ph-plan` be installed.
Absence degrades a run rather than stopping it. This is weaker than the Library
plugin relationship, where the dependency is hard and the material is shared
rather than produced.

## Dimension

One of the four axes of uncertainty a task can carry: **problem** (what and why),
**shape** (structure and types), **approach** (implementation path), and
**verification** (how anyone knows it is done). A dimension is either *settled* or
*open*; there is no partial state. The set of settled dimensions is the Rigor
signal.

## Tier

A rung on the single effort ladder every model choice resolves to: **scan** <
**scoped** < **judgment** < **divergent** < **panel**, strictly ordered, no ties.
Skills name tiers, never models — the mapping from tier to an actual model is
per-Harness and written by a setup skill. All four dimensions settled means
`scoped`.

## Decision ticket

A ticket whose purpose is to close a Dimension for other tickets rather than to
ship anything. Whoever closes it — human or agent — edits the `settled:` block
in each blocked ticket's description in place, and posts a comment there saying
which dimension was decided and with what. The comment carries no block of its
own.

## Scout map

The record of an Effort too big for one planning session, kept on the Issue
tracker by `ph-plan`'s `scout` skill. It names a destination, usually a spec,
and lists the Decision tickets closed on the way there. It is an index: each
decision lives in its ticket, and the map holds a one-line gist and a link. A
map closes when its Frontier is empty and nothing is left unspecified.

## Frontier

The Decision tickets on a Scout map that someone can work now: open, not
blocked by another open ticket, and not assigned to anyone. Questions that
can't yet be stated precisely enough to ticket are not on the Frontier. They
wait in the map's "Not yet specified" section until an answer makes them sharp.

## One-way door

A decision whose cost to undo is real: a schema change or data migration, a
public API or anything external consumers depend on, anything that deletes or
irreversibly rewrites data, and auth, billing, or security boundaries. On live
systems the list grows: deleting a resource, a DNS or mail-routing cutover,
rotating or revoking a credential, and any change whose effect is cached
somewhere the operator cannot purge. Every
other decision is a two-way door, cheaper to correct on review than to plan
for. At a one-way door the Rigor signal leaves open, `ph-build` stops instead
of building.

## Issue tracker

The system a repo records its tickets in, together with wherever its specs,
maps, and research live, as declared in that repo's
`docs/agents/issue-tracker.md`. Backend-neutral: GitHub, GitLab, Jira, Linear,
or local markdown are all issue trackers. Prose that holds for every backend
says "issue tracker" and "where your `issue-tracker.md` says," never a backend
name.

## Effort

A body of work planned together: the parent its tickets hang under, plus the
specs, maps, and research written for it. Effort is a role, and each Issue
tracker fills it differently. It can be a parent ticket with wiki pages beside
it, or a milestone whose description links the project's documents. The repo's
`docs/agents/issue-tracker.md` names the concrete form.

## Verification methodology

What `verification: settled` actually carries: one stated way of proving the work
is done, shared by every ticket in a work set. Its purpose is consistency, not
permission — an agent picking up any ticket in the set verifies the same way as an
agent picking up any other, instead of each inventing a method.

`verification: open` therefore means "no shared methodology was stated, use the
standard test-first default," not "testing is optional." Skipping tests remains a
separate in-the-moment judgment about an expensive test path, unrelated to this
Dimension.

## Verification skill

A project-local skill, written by `ph-build:create-verification-skill`, that
drives the consumer's app the way a user does and captures evidence. It proves
the cases someone drove. Always named `verify`. Distinct from the `verification`
Dimension, which is a planning state, and from a Formal verification skill.

## Formal verification skill

A project-local skill, written by `create-formal-verification-skill`, that checks
one stated property of named code across every case in a stated scope (every
step order in a model, every input up to a bound) with a model checker, prover,
or code-level verifier. It records the code it covers and the commit at which
that coverage was last confirmed. It is named for the area it guards, never
`verify`, so it cannot collide with a Verification skill.

## Environment

One concrete set of live systems an Operator works on under a single set of
conventions: a client's hosting platform, an agency's AWS organization, a fleet
of servers. Two environments can run the same products and still need
different procedures, so a procedure is written for an environment, never for a
product.

## Runbook skill

A skill that `ph-ops` writes for one Environment and keeps current. It is not
part of the plugin. It standardizes how work on that environment is done, such
as a DNS cutover for that client. Like a Verification skill, it is generated
and maintained, never shipped, because the details of each environment differ.
For each task type it states a trigger, a procedure, and the Escalations that
hand work back to the human. It records each environment fact with the read-only
probe that re-derives it, and applies Method skills by name without restating
them. It lives in a consumer-owned ops repo where one exists, otherwise at user
level. Some of its procedures may run without a human. Which ones qualify is
still an open question.

## Escalation

A numbered point in a Runbook skill task where the work returns to the human.
It has one of four types: **verify** (confirm an observed result), **review**
(accept a plan or diff before a write), **input** (supply a value only the human
has), or **act** (perform the step yourself, through a wizard). Escalations are
where any gate on running a procedure unattended attaches.

## Confirmation record

The point a Runbook skill was last confirmed to describe its Environment: a
timestamp, a digest of every probe's output, the Provider package and Method
skill versions in force, and the runbook's commit when it lives in git. It is
the live-system counterpart of a Formal verification skill's sync commit.
Maintenance reruns the probes against it. A difference that no run log explains
is drift, which is escalated rather than absorbed.

## Scratch and Record

Where a skill's generated artifact lives. **Scratch** is the default: under
`.audit/` in the working repo, kept out of git by an `.audit/.gitignore`
containing `*` that the first write creates. The name is historical; `.audit/`
holds any generated artifact, not only audit trails. A **Record** is a scratch
artifact promoted, by copy, into a purpose-named folder under `docs/` and
committed, because a reviewer needs it to trust a result or it proves something
worth keeping. Never `git add -f` a scratch file. First used by
`show-me-your-work` (`docs/decision-trails/`), then by `sitrep`.
