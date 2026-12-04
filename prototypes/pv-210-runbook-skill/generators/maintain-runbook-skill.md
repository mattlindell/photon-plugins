# Outline: `ph-ops:maintain-runbook-skill` (PROTOTYPE)

Modeled on `maintain-formal-verification-skill`. A formal check can pass while
it describes code that no longer exists. A runbook can likewise read as correct
while it describes an environment that changed outside it. That is the
dangerous case.

## Outcomes, per fact and per task

- **in sync**: every probe matches FACTS.md.
- **updated**: the environment changed, the change is explained (a run log of
  this runbook, or the human confirms it was intended), and the runbook now
  describes it.
- **unexplained drift**: the environment changed and nothing explains it.
  Escalate (`review`). Never update the fact silently. Drift here can be an
  incident.
- **blocked**: a probe could not run (credential expired, provider package
  gone). Do not move the confirmation record.

## Pass

1. **Load the runbook** and its confirmation record.
2. **Rerun every probe.** Diff against FACTS.md.
3. **Explain each difference** from this runbook's run logs since
   `confirmed_at`. A difference with no run log behind it is unexplained drift.
4. **Check the moving parts around the facts:** provider package versions,
   method-skill versions (did a section a task names change or disappear?), and
   credential scope (still the narrowest the service allows?).
5. **Update from the environment, not from the result.** Rewrite affected
   preconditions, plans, and verification steps. A task whose One-way door plan
   changes goes back through `review` on its next run.
6. **Rerun the read-only proof** that create used, then move the confirmation
   record: `confirmed_at`, `probes_digest`, versions, `runbook_commit` when the
   runbook lives in git.

## Triggers

On request, after any task run (light pass over the facts that task touched),
or on a schedule. The scheduled pass is read-only and is itself a candidate for
running unattended (PV-212).

## Edit scope

Edit only the runbook. Never change the environment to match the runbook.
