# Outline: `ph-ops:create-runbook-skill` (PROTOTYPE)

Modeled on `create-verification-skill` (interview the repo, not the user) and
`create-formal-verification-skill` (record coverage and the point it was
confirmed at). Here the thing interviewed is a live Environment, and every
interview step is read-only.

## 1. Ask the human only what cannot be observed

- **Boundary.** What is this Environment's name, and which domains, accounts,
  sites, or tenants are inside it? One runbook per Environment.
- **Task types.** Which kinds of work do you want delegated here? Offer the ones
  the method skills cover (DNS cutover, mail-auth record, TLS check) plus "other".
- **Triggers.** For each task type, what starts it? (A request, a schedule, an
  event such as a DMARC report.)
- **Escalation preferences.** Beyond the defaults (every write confirmed, every
  One-way door planned), where do you want to see the work before it goes on?
- **Human-only access.** Which systems does only the human sign in to?

## 2. Observe everything else, read-only

- Detect which Provider packages are installed and authenticated (MCP server
  list, CLI `whoami` or equivalent, SSH agent). Recommend from the setup-ph-ops
  catalog where a system has none. Never install one.
- For each system, find the narrowest credential the service allows. Compare it
  with what is configured. Record the gap when the service cannot scope that
  narrowly (Non-negotiable: least privilege).
- Probe every fact the chosen task types depend on, and record each probe beside
  its value. A fact with no probe is recorded as `unprobed`.

## 3. Write the runbook

- `SKILL.md`: Environment table, task table (Trigger, Door, Escalations,
  Unattended candidate), escalation types, method skills applied, confirmation
  record.
- `references/FACTS.md`: fact, last observed value, probe.
- `references/tasks/<task>.md`: Trigger, Preconditions (read before write),
  One-way door plan (one-way tasks only), Procedure, Verification after the
  change, Escalations table, Last run.
- `wizards/`: through `ph-build:wizard`, one wizard per `act` step and one per
  credential the scripts fallback needs. A credential wizard writes only to the
  gitignored local file, through `ask_secret`.
- Name: `runbook-<environment>`. Location: see the open question in the
  prototype README.

## 4. Prove it without writing

Run every precondition probe and every post-change verification of each task
against the live environment as it is now. Both are read-only, so the run must
pass on the current state. Trace each wizard statically (`bash -n`, shellcheck,
every value lands where the task expects). **Never perform a write to prove the
runbook.** A runbook whose read-only steps have never run is a draft.

## 5. Hand off

Say which tasks are covered, which facts are unprobed, which credential gaps
were recorded, and which task is the strongest unattended candidate. Point at
`maintain-runbook-skill`.
