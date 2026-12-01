---
name: foreman-claims
description: Model-check the Foreman's Claim protocol with TLA+ and TLC. Use when a change touches the Foreman's numbered steps, the Kiro Crew driver's lock or hand-off handling, a Worker's Claim-role writes in the Implement a ticket adapter, or ADR-0005, or when asked whether concurrent Foreman runs can over-claim, double-start a Worker, strand a ticket, or release another run's lock.
---

# Foreman claims

`model/ForemanClaims.tla` is a design-level TLA+ model of the Claim protocol
under concurrent Foreman runs, Workers, and the Crew driver. TLC explores every
order of their steps within the bounds below and checks five properties.
Every action in the model names the Foreman step, driver function, or Worker
event it stands for. The table in [Coverage](#coverage) has the full mapping.

## Does your change touch it?

It does if you changed any of these files since the sync commit:

```bash
git log --oneline de2a477..HEAD -- \
  plugins/ph-build/skills/foreman/SKILL.md \
  plugins/ph-build/skills/foreman/references/DRIVERS.md \
  plugins/ph-build/skills/foreman/scripts/crew_driver.py \
  plugins/ph-build/skills/dispatch/playbooks/implement-a-ticket.md \
  docs/adr/0005-the-tracker-holds-the-claim.md \
  docs/adr/0007-the-work-item-lifecycle-is-declared-per-repo.md
```

A change that adds, removes, reorders, or merges a tracker write, a lock read
or write, or a hand-off file write must also change the model. A wording change
that alters none of these does not, but you still move the sync commit (see
[Keeping it in step](#keeping-it-in-step)).

## Run it

```bash
mise x java@temurin-21.0.13+9.0.LTS -- python .claude/skills/foreman-claims/scripts/check.py
```

- **Pinned tools.** TLC is `tla2tools.jar` v1.7.4, verified by SHA-256 and
  downloaded once to `~/.cache/foreman-claims/` (override with
  `FOREMAN_CLAIMS_CACHE`). Java is Temurin 21.0.13. Any Java 11+ on `PATH` also
  works without `mise x`.
- **Run time.** 17 TLC runs, about a minute in total. Most of that minute is
  the passing checks; a violation is found in seconds. A check that *passes*
  in `lock-goes-stale` explores every overlapping interleaving and took over
  ten minutes when measured once, so expect the run to slow down sharply once
  F3 and F4 are fixed.
- **Subsets.** Use `--only SlotBound` or `--only @ideal` to run fewer checks.
  Add `--trace` to print TLC's counterexample for every check that did not
  pass.
- **Exit code.** 0 when every result matches its recorded expectation, 1 on
  any `MISMATCH`, and 2 when Java is missing.
- **CI.** CI does not run this check, because it has no Java. Run it by hand on
  any change that touches the files above.

## Properties

Each property is a TLA+ definition in the model.

| Property | In one sentence | Harm it guards against |
| --- | --- | --- |
| `SlotBound` | Live Claims (`agent-claimed` or `agent-working`, assigned to the user) never exceed `max_workers`. | More Workers run at once than the budget allows. |
| `OneWorkerPerTicket` | No ticket ever has two Worker sessions at once. | Two agents build the same ticket and open duplicate branches and PRs. |
| `NoStrandedTicket` | A ticket in the start status with no Claim role always has a Worker on it or a live Foreman mid-Claim on it. | The ticket sits In Progress, unowned, and neither reconcile nor step 4 will ever pick it up again. |
| `LockReleasedByOwner` | No Foreman run deletes a lock that holds another run's token. | A late run frees the schedule while a newer Foreman is still running, so a third run can overlap it. |
| `DeadClaimRepaired` (liveness) | A live Claim with no Worker and no pending hand-off is eventually requeued or stalled. | A dead Worker holds its slot forever (ADR-0005's second defect). |

## Environments

Each invariant runs in four environments. The liveness property runs in
`ideal` only, because a Foreman that may crash forever can never reap
anything.

| Environment | What may happen beyond `ideal` |
| --- | --- |
| `ideal` | Workers may die, and any tracker call may fail. Foreman runs never crash or overlap. Every hand-off is sent, and its Worker makes its start write, within `orphan_minutes` of the Claim and before the next Foreman run reconciles. |
| `foreman-crashes` | A Foreman session dies at any step. Its lock then goes stale and the driver starts a new run. |
| `lock-goes-stale` | A live Foreman outlasts `lock_stale_secs`, so a second run overlaps it. |
| `slow-workers` | A hand-off waits unsent, or a Worker's start write lands late: after `orphan_minutes`, or after the next run reconciles. |

The bounds are 2 tickets, 2 Foreman run ids reused across runs, and
`max_workers` = 1, with at most 2 Workers per ticket (state constraint
`Bounded`). Tickets and run ids are symmetric for the invariants. The `ideal`
state space has about 510,000 distinct states.

## Findings

The protocol as written breaks these properties. `check.py` records each
finding in `FINDINGS` as an expected violation, so a passing run means nothing
changed. When a fix lands, delete the finding's entries from `FINDINGS` and the
row here, and the check must then pass.

**F1. A Foreman that dies mid-Claim strands the ticket.** Violates
`NoStrandedTicket` in `foreman-crashes`. Trace:

1. The Foreman reconciles, counts one free slot, and finds T eligible.
2. Step 4.1 assigns T to the current user.
3. Step 4.2 moves T to In Progress.
4. The Foreman session dies before step 4.3 applies `agent-claimed`.

T is now In Progress, assigned, carrying `ready-for-agent`, with no Claim role.
Step 2 reconciles only tickets with a Claim role, and step 4 claims only from
To Do, so no later run touches T. The undo in step 4 covers a failed call, not
a dead session.

**F2. An orphan requeue starts a second Worker when a Worker is slow.**
Violates `OneWorkerPerTicket` in `slow-workers`. The same root cause also
breaks `SlotBound` and `NoStrandedTicket` there. Trace:

1. A run claims T and writes `T.json`. The driver sends it, and Worker W1 has
   its prompt.
2. W1 has not yet replaced `agent-claimed` with `agent-working` when T passes
   `orphan_minutes`.
3. The next run's step 2 sees `agent-claimed` past `orphan_minutes` and
   rewrites `T.json`.
4. The driver sends it to a new session, W2. T now has two Workers.

The orphan clock is the move into the start status (`startedAt`), and a
requeue does not reset it. Every run therefore requeues T again until some
Worker makes its start write. Two consequences follow:

- A Worker's start write replaces any Claim role, so a late W2 can turn
  `agent-stalled` back into `agent-working` after the reaper freed that slot.
  Live Claims then exceed `max_workers`.
- A late W2 on a ticket that W1 already halted moves it back to In Progress.

**F3. Overlapping runs claim from stale reads.** Violates `SlotBound`,
`OneWorkerPerTicket`, and `NoStrandedTicket` in `lock-goes-stale`. Here is the
`OneWorkerPerTicket` trace:

1. Run A starts and outlasts `lock_stale_secs`, so the driver starts run B.
2. A and B both read the eligible tickets while T is still in To Do.
3. A claims T (steps 4.1–4.3) and writes `T.json`, and the driver starts
   Worker W1.
4. B writes the same Claim again, because step 4 never re-reads eligibility.
   It then rewrites `T.json`, and the driver starts W2.

The `SlotBound` trace is shorter. B's step 3 counts free slots while A's Claim
is between step 4.2 and 4.3, where it carries no role. B therefore sees a free
slot and claims a second ticket.

**F4. The lock release is a read then a delete.** Violates
`LockReleasedByOwner` in `lock-goes-stale`. Trace:

1. Run A, past `lock_stale_secs`, reaches step 7 and reads `foreman.lock`. The
   file holds A's token.
2. The driver's `_start_foreman` finds the lock stale, writes B's token, and
   starts run B.
3. A deletes `foreman.lock`, which now holds B's lock.

The token check in step 7 narrows this window to the gap between two tool
calls, but it does not close it.

## Reading a failure

TLC searches breadth-first, so the trace it prints is already the shortest path
to the violation. A run reports only the first property it finds broken, which
is why each property runs on its own.

1. Rerun the one check with `--only <Property>@<env> --trace`. The output uses
   `-difftrace`, so each state lists only the variables that changed.
2. Name each step by its action. The action's comment in the model names the
   Foreman step, driver function, or Worker event.
3. Replay the trace against those sources. If a step cannot happen in the real
   protocol, the model is wrong. Fix the model and say what was wrong. If every
   step can happen, it is a finding. Report it as steps in the Foreman's own
   words, as the Findings above do. Do not weaken a property or an environment
   to make it pass, and do not change the Foreman unless asked.

A `got error: deadlock` result, or any other `error:`, is a modeling error,
not a finding.

## Proof that each property can fail

Each property was shown failing on a scratch break of the real protocol. The
check was then shown back at its recorded result after the break was
reverted.

| Property | Scratch break, and the Foreman text it contradicts | Caught by |
| --- | --- | --- |
| `SlotBound` | Step 3 counts only `agent-working` as live. In `Reconcile`, `left` counts `{t \in LiveClaims : role[t] = "working"}`. | `SlotBound@ideal` |
| `OneWorkerPerTicket` | Step 2 requeues any live Claim past `orphan_minutes`, not just `agent-claimed`. In `Reconcile`, `orphan` drops `role[t] = "claimed"`. | `OneWorkerPerTicket@ideal` |
| `NoStrandedTicket` | Step 4 skips the undo when applying `agent-claimed` fails. `LabelFails` goes straight to `"pick"`. | `NoStrandedTicket@ideal` |
| `LockReleasedByOwner` | First a scratch fix: `ReadLock` and `DeleteLock` merge into one atomic compare-and-delete, and `@lock-goes-stale` passes. Then the break on top: step 7 deletes without comparing the token. | `LockReleasedByOwner@lock-goes-stale` |
| `DeadClaimRepaired` | Step 2 drops the reaper. In `Reconcile`, `stall` is `{}`. | `DeadClaimRepaired@ideal` |

To prove a new or changed property the same way, break the model where it
mirrors the Foreman, run the one check, and confirm that it fails. Then revert
with `git checkout -- .claude/skills/foreman-claims/model`.

## Keeping it in step

The sync commit is the last commit at which this model was confirmed to
describe the covered files.

**Sync commit:** `de2a477`

When your change touches covered code:

1. Update the action that represents the changed step, and keep one tracker
   call as one action. Update its comment and the Coverage table.
2. Run the full check. Judge each `MISMATCH` as [Reading a failure](#reading-a-failure)
   says.
3. If you added or changed a property, prove that it can fail as above.
4. Set the sync commit to the commit you checked, in the `git log` command at
   the top and on the line above.

Move the sync commit only after the check runs and every result is explained.
For drift that built up across commits made without this skill, use
`/ph-build:maintain-formal-verification-skill`.

## Coverage

Coverage is recorded as of the sync commit. Paths are relative to
`plugins/ph-build/skills/`.

| Model action | Represents |
| --- | --- |
| `StartForeman` | `foreman/scripts/crew_driver.py` `_start_foreman`: write a fresh token into the lock, then send `/ph-build:foreman`. A failed send deletes the lock it just wrote, which leaves no trace. |
| `LockExpires` | `crew_driver.py` `_start_foreman`: a lock older than `lock_stale_secs` no longer blocks. |
| `StartWorker` | `crew_driver.py` `_start_workers`: send the hand-off to a new session, then delete the file. |
| `Reconcile` | `foreman/SKILL.md` step 2 (the live-Claim query and ages) and step 3 (free slots) |
| `Stall` | Step 2: replace `agent-working` with `agent-stalled` |
| `ReadEligible` | Steps 3–4: skip step 4 at zero slots; otherwise read the eligible tickets |
| `Pick` | Step 4: take tickets until the free slots are used |
| `Assign`, `AssignFails` | Step 4.1 |
| `Move`, `MoveFails` | Step 4.2 |
| `Label`, `LabelFails` | Step 4.3, and the rule "If the tracker rejects the Claim role itself, undo, notify, and claim nothing more" |
| `Undo` | Step 4: "undo what you wrote to that ticket and skip it" |
| `WriteHandoff` | Step 5 |
| `ReadLock`, `DeleteLock` | Step 7 |
| `ForemanDies` | A Foreman session that dies at any step |
| `WorkerStarts` | `dispatch/playbooks/implement-a-ticket.md`, the `start` event |
| `WorkerOpensPR` | Implement a ticket, the `review requested` event, with Linear's automation moving the ticket to In Review |
| `WorkerHalts` | Implement a ticket, Halt steps 1–3 |
| `WorkerDies` | A Worker session that dies without writing |
| `OrphanAges`, `ReaperAges` | ADR-0005: Claim age measured from entering the start status (ADR-0007) |

## Not covered

- **Multiple repos and multiple tracker users.** The model has one repo, one
  user, and no blockers. Oldest-first ordering is replaced by any order.
- **Step 1, step 6, and the Foreman's guard.** These are reads and replies
  with no Claim writes.
- **Undo as several calls.** The model writes the undo as one step, so it
  cannot model a crash halfway through an undo.
- **Worker writebacks as several calls.** The Worker's Halt and Stall writes
  are each one step. A Worker reporting its own Stall is not modeled.
- **Driver details.** The driver's `slots.json` dedupe of failed sends is not
  modeled, and a failed send is treated as a delay. The Foreman interval is
  not modeled either; it only delays runs.
- **Human edits.** A human can move a stalled ticket back to To Do or edit
  roles. Neither is modeled.
- **Linear's `startedAt` on re-entry.** The model assumes `startedAt` resets
  when a ticket re-enters the start status from another status. That
  assumption is unverified.
- **Bounds.** The check covers 2 tickets, 2 overlapping runs, and
  `max_workers` = 1. A pass covers these bounds, not every size.
- **The real tracker and Crew API.** This is a model of the prose protocol.
  It does not test the tracker or the Crew API.
