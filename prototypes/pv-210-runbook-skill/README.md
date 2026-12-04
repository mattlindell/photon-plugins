# PROTOTYPE: Runbook skill shape (PV-210)

Throwaway. This branch is never merged. It answers one question: **what does a
generated Runbook skill contain, and what do its create and maintain generators
ask and record?**

The artifact is a document shape, not logic or UI, so it is a rough draft and
not an HTML demo. Everything here is sanitized: `example.org`, documentation IPs
(`192.0.2.0/24`, `198.51.100.0/24`), and generic provider names.

## What's here

```text
generated/runbook-example-org/         what create-runbook-skill would write for one Environment
  SKILL.md                             index: environment, provider packages, credentials, task table, confirmation record
  references/FACTS.md                  every environment fact, each with the read-only probe that re-derives it
  references/tasks/dns-cutover.md      one-way door: full plan, attended throughout
  references/tasks/mail-auth-record.md two-way door: attended write, method skill does the heavy lifting
  references/tasks/tls-expiry-check.md read-only: the candidate for unattended (PV-212)
  wizards/registrar-ns-change.sh       a human-only step, as a wizard (stages only; library elided)
  wizards/dns-token.sh                 least-privilege credential setup, as a wizard
generators/
  create-runbook-skill.md              outline: what it asks, observes, records, and proves
  maintain-runbook-skill.md            outline: drift detection against the confirmation record
```

## Shape decisions to react to

1. **Every task type is a Trigger, a Procedure, and Escalations.** Escalations
   are numbered (`E1`, `E2`, …) and typed `verify`, `review`, `input`, or `act`.
   `act` means a human performs the step, through a wizard. PV-212 attaches its
   unattended gate to these IDs.
2. **Facts carry their probe.** A fact without a read-only command that
   re-derives it is marked `unprobed` and treated as stale. That makes drift
   detectable, which is the live-system stand-in for a Formal verification
   skill's sync commit.
3. **The confirmation record is a snapshot, not a commit.** It stores the date,
   the probe outputs' digests, and the provider package and method-skill
   versions in force. A commit exists only if the runbook lives in a git repo.
4. **Method skills are applied by name, never restated.** A task step says
   "apply `ph-ops:dns-cutover` §lower-ttl with these values". The runbook holds
   the values and the method skill holds the method.
5. **Provider packages are recorded per system, not per environment.** One
   Environment can use the Cloudflare MCP for DNS, SSH for the host, and a
   wizard for the registrar.
6. **Human-only steps and credential setup are wizards** (`ph-build:wizard`),
   kept with the runbook because procedures repeat. A wizard writes secrets only
   to the gitignored credential file, through `ask_secret`.
7. **Every run leaves a run log** in Scratch (`.audit/runbook-example-org/`),
   with a read-before-write snapshot that the rollback uses.

## Open questions

- **Where does a runbook live?** (a) a consumer-owned ops repo per client, at
  `.claude/skills/runbook-<env>/`, which gives you git history and a real commit
  to confirm against; (b) user-level `~/.claude/skills/runbook-<env>/`, with no
  repo; or (c) either, with (a) preferred. The prototype assumes (c).
- **Is `act` a fourth escalation type,** or a procedure step that happens to
  run as a wizard?
- **Does the write-safety core own the read-before-write snapshot and the run
  log,** so every task file only names what to snapshot?
