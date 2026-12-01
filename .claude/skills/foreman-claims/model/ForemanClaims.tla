--------------------------- MODULE ForemanClaims ---------------------------
(***************************************************************************)
(* Design-level model of the Foreman Claim protocol under concurrent runs. *)
(*                                                                         *)
(* Every action names what it represents:                                  *)
(*   "Foreman step N"  plugins/ph-build/skills/foreman/SKILL.md            *)
(*   "crew_driver.f"   plugins/ph-build/skills/foreman/scripts/crew_driver.py *)
(*   "Worker <event>"  plugins/ph-build/skills/dispatch/playbooks/         *)
(*                     implement-a-ticket.md, Tracker writeback            *)
(*                                                                         *)
(* One repo, one tracker user, no blockers. Each tracker call is one step. *)
(* Time is abstract: a Claim's age only grows, and orphan_minutes is less  *)
(* than reaper_minutes.                                                    *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets, TLC

CONSTANTS
    Tickets,        \* tickets that start in Todo carrying ready-for-agent
    Runs,           \* Foreman run ids; a run's id is also its lock_token
    MaxWorkers,     \* max_workers
    ForemanCrashes, \* TRUE: a Foreman session can die at any step
    LockGoesStale,  \* TRUE: a live Foreman can outlast lock_stale_secs
    SlowWorkers     \* TRUE: a Worker can make its start write after orphan_minutes

None == "none"
LiveRoles == {"claimed", "working"}

VARIABLES
    \* Tracker, per ticket (ADR-0005: the tracker holds the Claim)
    status,     \* "Todo" | "Start" (the lifecycle start status) | "Review"
    assigned,   \* assigned to the current tracker user
    role,       \* Claim role: None | "claimed" | "working" | "stalled"
    ready,      \* carries ready-for-agent
    orphanAge,  \* in the start status longer than orphan_minutes
    reaperAge,  \* in the start status longer than reaper_minutes
    \* Local files and sessions
    handoff,    \* <handoff_dir>/<KEY>.json exists
    starting,   \* Worker sessions sent their prompt, start write not yet made
    working,    \* Worker sessions past their start write
    lock,       \* token in foreman.lock, or None when the file is absent
    lockStale,  \* foreman.lock is older than lock_stale_secs
    \* Foreman run state, per run
    pc,
    toStall,    \* step 2: agent-working past reaper_minutes, not yet rewritten
    requeue,    \* step 2: agent-claimed past orphan_minutes
    slots,      \* step 3: free slots left
    elig,       \* step 4: eligible tickets not yet tried
    cur,        \* step 4: ticket being claimed
    didAssign,  \* step 4.1 wrote the assignee (undo must clear it)
    didMove,    \* step 4.2 wrote the status (undo must move it back)
    undoThen,   \* where the run goes after an undo: "pick" or "handoff"
    claimed,    \* step 4: new Claims this run
    \* History
    foreignRelease \* some run deleted a lock holding another run's token

tracker == <<status, assigned, role, ready, orphanAge, reaperAge>>
local   == <<handoff, starting, working, lock, lockStale>>
run     == <<pc, toStall, requeue, slots, elig, cur, didAssign, didMove, undoThen, claimed>>
vars    == <<tracker, local, run, foreignRelease>>

Live(t) == role[t] \in LiveRoles /\ assigned[t]
LiveClaims == {t \in Tickets : Live(t)}
Workers(t) == starting[t] + working[t]

Init ==
    /\ status = [t \in Tickets |-> "Todo"]
    /\ assigned = [t \in Tickets |-> FALSE]
    /\ role = [t \in Tickets |-> None]
    /\ ready = [t \in Tickets |-> TRUE]
    /\ orphanAge = [t \in Tickets |-> FALSE]
    /\ reaperAge = [t \in Tickets |-> FALSE]
    /\ handoff = [t \in Tickets |-> FALSE]
    /\ starting = [t \in Tickets |-> 0]
    /\ working = [t \in Tickets |-> 0]
    /\ lock = None
    /\ lockStale = FALSE
    /\ pc = [r \in Runs |-> "idle"]
    /\ toStall = [r \in Runs |-> {}]
    /\ requeue = [r \in Runs |-> {}]
    /\ slots = [r \in Runs |-> 0]
    /\ elig = [r \in Runs |-> {}]
    /\ cur = [r \in Runs |-> None]
    /\ didAssign = [r \in Runs |-> FALSE]
    /\ didMove = [r \in Runs |-> FALSE]
    /\ undoThen = [r \in Runs |-> "pick"]
    /\ claimed = [r \in Runs |-> {}]
    /\ foreignRelease = FALSE

ClearRun(r) ==
    /\ toStall' = [toStall EXCEPT ![r] = {}]
    /\ requeue' = [requeue EXCEPT ![r] = {}]
    /\ slots' = [slots EXCEPT ![r] = 0]
    /\ elig' = [elig EXCEPT ![r] = {}]
    /\ cur' = [cur EXCEPT ![r] = None]
    /\ didAssign' = [didAssign EXCEPT ![r] = FALSE]
    /\ didMove' = [didMove EXCEPT ![r] = FALSE]
    /\ undoThen' = [undoThen EXCEPT ![r] = "pick"]
    /\ claimed' = [claimed EXCEPT ![r] = {}]

(***************************************************************************)
(* Driver                                                                  *)
(***************************************************************************)

\* crew_driver._start_foreman: no fresh lock is held, so write a fresh token
\* into foreman.lock and send /ph-build:foreman. A failed send deletes the
\* lock it just wrote, which leaves no trace, so it is not modeled.
StartForeman(r) ==
    /\ pc[r] = "idle"
    /\ lock = None \/ lockStale
    /\ lock' = r
    /\ lockStale' = FALSE
    /\ pc' = [pc EXCEPT ![r] = "reconcile"]
    /\ ClearRun(r)
    /\ UNCHANGED <<tracker, handoff, starting, working, foreignRelease>>

\* Time passes until foreman.lock is older than lock_stale_secs. Without
\* LockGoesStale this happens only to the lock of a run that died.
LockExpires ==
    /\ lock /= None
    /\ ~lockStale
    /\ LockGoesStale \/ pc[lock] = "idle"
    /\ lockStale' = TRUE
    /\ UNCHANGED <<tracker, handoff, starting, working, lock, run, foreignRelease>>

\* crew_driver._start_workers: send the hand-off to a new top-level session,
\* then delete the file. A failed send leaves the file for the next tick.
StartWorker(t) ==
    /\ handoff[t]
    /\ handoff' = [handoff EXCEPT ![t] = FALSE]
    /\ starting' = [starting EXCEPT ![t] = @ + 1]
    /\ UNCHANGED <<tracker, working, lock, lockStale, run, foreignRelease>>

(***************************************************************************)
(* Foreman run r                                                           *)
(***************************************************************************)

\* Foreman step 2, the query: every ticket carrying agent-claimed or
\* agent-working assigned to the current user, with its age. Step 3 counts
\* the free slots from the live Claims left after reconciling.
\* Unless SlowWorkers, every hand-off is sent and its Worker makes its start
\* write before the next Foreman run reconciles (foreman_every_secs is far
\* longer than a send plus a Worker's first tracker write).
Reconcile(r) ==
    /\ pc[r] = "reconcile"
    /\ SlowWorkers \/ \A t \in Tickets : starting[t] = 0 /\ ~handoff[t]
    /\ LET stall == {t \in LiveClaims : role[t] = "working" /\ reaperAge[t]}
           orphan == {t \in LiveClaims : role[t] = "claimed" /\ orphanAge[t]}
           left == Cardinality(LiveClaims \ stall)
       IN /\ toStall' = [toStall EXCEPT ![r] = stall]
          /\ requeue' = [requeue EXCEPT ![r] = orphan]
          /\ slots' = [slots EXCEPT ![r] = IF left < MaxWorkers THEN MaxWorkers - left ELSE 0]
    /\ pc' = [pc EXCEPT ![r] = "stall"]
    /\ UNCHANGED <<tracker, local, elig, cur, didAssign, didMove, undoThen, claimed, foreignRelease>>

\* Foreman step 2, the reaper: replace agent-working with agent-stalled.
Stall(r, t) ==
    /\ pc[r] = "stall"
    /\ t \in toStall[r]
    /\ role' = [role EXCEPT ![t] = "stalled"]
    /\ toStall' = [toStall EXCEPT ![r] = @ \ {t}]
    /\ UNCHANGED <<status, assigned, ready, orphanAge, reaperAge, local,
                   pc, requeue, slots, elig, cur, didAssign, didMove, undoThen, claimed, foreignRelease>>

\* Foreman steps 3-4: at zero free slots skip step 4; otherwise read the
\* eligible tickets: ready-for-agent, in To Do, unassigned or assigned to
\* the current user.
ReadEligible(r) ==
    /\ pc[r] = "stall"
    /\ toStall[r] = {}
    /\ elig' = [elig EXCEPT ![r] =
            IF slots[r] = 0 THEN {} ELSE {t \in Tickets : ready[t] /\ status[t] = "Todo"}]
    /\ pc' = [pc EXCEPT ![r] = "pick"]
    /\ UNCHANGED <<tracker, local, toStall, requeue, slots, cur, didAssign, didMove, undoThen, claimed, foreignRelease>>

\* Foreman step 4: take the next eligible ticket (any order; the model does
\* not know which is oldest) until the free slots are used.
Pick(r) ==
    /\ pc[r] = "pick"
    /\ IF slots[r] = 0 \/ elig[r] = {}
       THEN /\ pc' = [pc EXCEPT ![r] = "handoff"]
            /\ UNCHANGED <<elig, cur, didAssign, didMove>>
       ELSE \E t \in elig[r] :
            /\ cur' = [cur EXCEPT ![r] = t]
            /\ elig' = [elig EXCEPT ![r] = @ \ {t}]
            /\ didAssign' = [didAssign EXCEPT ![r] = FALSE]
            /\ didMove' = [didMove EXCEPT ![r] = FALSE]
            /\ pc' = [pc EXCEPT ![r] = "assign"]
    /\ UNCHANGED <<tracker, local, toStall, requeue, slots, undoThen, claimed, foreignRelease>>

\* Foreman step 4.1: assign the ticket to the current user, unless it already is.
Assign(r) ==
    /\ pc[r] = "assign"
    /\ LET t == cur[r] IN
       /\ assigned' = [assigned EXCEPT ![t] = TRUE]
       /\ didAssign' = [didAssign EXCEPT ![r] = ~assigned[t]]
    /\ pc' = [pc EXCEPT ![r] = "move"]
    /\ UNCHANGED <<status, role, ready, orphanAge, reaperAge, local,
                   toStall, requeue, slots, elig, cur, didMove, undoThen, claimed, foreignRelease>>

\* Foreman step 4.1 fails: nothing was written, so skip the ticket.
AssignFails(r) ==
    /\ pc[r] = "assign"
    /\ cur' = [cur EXCEPT ![r] = None]
    /\ pc' = [pc EXCEPT ![r] = "pick"]
    /\ UNCHANGED <<tracker, local, toStall, requeue, slots, elig, didAssign, didMove, undoThen, claimed, foreignRelease>>

\* Foreman step 4.2: move the ticket to the start status. Entering it starts
\* the Claim clock (Linear startedAt).
Move(r) ==
    /\ pc[r] = "move"
    /\ LET t == cur[r] IN
       /\ status' = [status EXCEPT ![t] = "Start"]
       /\ orphanAge' = [orphanAge EXCEPT ![t] = IF status[t] = "Start" THEN @ ELSE FALSE]
       /\ reaperAge' = [reaperAge EXCEPT ![t] = IF status[t] = "Start" THEN @ ELSE FALSE]
    /\ didMove' = [didMove EXCEPT ![r] = TRUE]
    /\ pc' = [pc EXCEPT ![r] = "label"]
    /\ UNCHANGED <<assigned, role, ready, local,
                   toStall, requeue, slots, elig, cur, didAssign, undoThen, claimed, foreignRelease>>

\* Foreman step 4.2 fails (no transition reaches the start status): undo,
\* skip the ticket.
MoveFails(r) ==
    /\ pc[r] = "move"
    /\ undoThen' = [undoThen EXCEPT ![r] = "pick"]
    /\ pc' = [pc EXCEPT ![r] = "undo"]
    /\ UNCHANGED <<tracker, local, toStall, requeue, slots, elig, cur, didAssign, didMove, claimed, foreignRelease>>

\* Foreman step 4.3: apply agent-claimed (a role change replaces the old role).
Label(r) ==
    /\ pc[r] = "label"
    /\ LET t == cur[r] IN
       /\ role' = [role EXCEPT ![t] = "claimed"]
       /\ claimed' = [claimed EXCEPT ![r] = @ \cup {t}]
    /\ slots' = [slots EXCEPT ![r] = @ - 1]
    /\ cur' = [cur EXCEPT ![r] = None]
    /\ pc' = [pc EXCEPT ![r] = "pick"]
    /\ UNCHANGED <<status, assigned, ready, orphanAge, reaperAge, local,
                   toStall, requeue, elig, didAssign, didMove, undoThen, foreignRelease>>

\* Foreman step 4.3 fails. A failed call undoes and skips the ticket; a
\* rejected Claim role undoes and claims nothing more in the repo.
LabelFails(r) ==
    /\ pc[r] = "label"
    /\ \E next \in {"pick", "handoff"} : undoThen' = [undoThen EXCEPT ![r] = next]
    /\ pc' = [pc EXCEPT ![r] = "undo"]
    /\ UNCHANGED <<tracker, local, toStall, requeue, slots, elig, cur, didAssign, didMove, claimed, foreignRelease>>

\* Foreman step 4: "undo what you wrote to that ticket". The model treats
\* the undo as one step.
Undo(r) ==
    /\ pc[r] = "undo"
    /\ LET t == cur[r] IN
       /\ status' = [status EXCEPT ![t] = IF didMove[r] THEN "Todo" ELSE @]
       /\ assigned' = [assigned EXCEPT ![t] = IF didAssign[r] THEN FALSE ELSE @]
    /\ cur' = [cur EXCEPT ![r] = None]
    /\ pc' = [pc EXCEPT ![r] = undoThen[r]]
    /\ UNCHANGED <<role, ready, orphanAge, reaperAge, local,
                   toStall, requeue, slots, elig, didAssign, didMove, undoThen, claimed, foreignRelease>>

\* Foreman step 5: write <handoff_dir>/<KEY>.json for each new Claim and
\* each requeued orphan, replacing any file already there.
WriteHandoff(r, t) ==
    /\ pc[r] = "handoff"
    /\ t \in requeue[r] \cup claimed[r]
    /\ handoff' = [handoff EXCEPT ![t] = TRUE]
    /\ requeue' = [requeue EXCEPT ![r] = @ \ {t}]
    /\ claimed' = [claimed EXCEPT ![r] = @ \ {t}]
    /\ UNCHANGED <<tracker, starting, working, lock, lockStale,
                   pc, toStall, slots, elig, cur, didAssign, didMove, undoThen, foreignRelease>>

\* Foreman step 7, the read: compare the lock's content with lock_token.
\* A different token (or no file) means leave it alone.
ReadLock(r) ==
    /\ pc[r] = "handoff"
    /\ requeue[r] \cup claimed[r] = {}
    /\ pc' = [pc EXCEPT ![r] = IF lock = r THEN "delete" ELSE "idle"]
    /\ UNCHANGED <<tracker, local, toStall, requeue, slots, elig, cur, didAssign, didMove, undoThen, claimed, foreignRelease>>

\* Foreman step 7, the delete. The Foreman reads the file and deletes it in
\* two tool calls, so the driver can replace the lock between them.
DeleteLock(r) ==
    /\ pc[r] = "delete"
    /\ foreignRelease' = (foreignRelease \/ (lock /= None /\ lock /= r))
    /\ lock' = None
    /\ lockStale' = FALSE
    /\ pc' = [pc EXCEPT ![r] = "idle"]
    /\ UNCHANGED <<tracker, handoff, starting, working,
                   toStall, requeue, slots, elig, cur, didAssign, didMove, undoThen, claimed>>

\* The Foreman session dies (crash, quota). It releases nothing.
ForemanDies(r) ==
    /\ ForemanCrashes
    /\ pc[r] \notin {"idle"}
    /\ pc' = [pc EXCEPT ![r] = "idle"]
    /\ ClearRun(r)
    /\ UNCHANGED <<tracker, local, foreignRelease>>

(***************************************************************************)
(* Worker for ticket t (implement-a-ticket.md, Tracker writeback)          *)
(***************************************************************************)

\* Worker `start`: replace any Claim role with agent-working, then apply the
\* `start` row (-> the start status).
WorkerStarts(t) ==
    /\ starting[t] > 0
    /\ starting' = [starting EXCEPT ![t] = @ - 1]
    /\ working' = [working EXCEPT ![t] = @ + 1]
    /\ role' = [role EXCEPT ![t] = IF @ = None THEN None ELSE "working"]
    /\ status' = [status EXCEPT ![t] = "Start"]
    /\ orphanAge' = [orphanAge EXCEPT ![t] = IF status[t] = "Start" THEN @ ELSE FALSE]
    /\ reaperAge' = [reaperAge EXCEPT ![t] = IF status[t] = "Start" THEN @ ELSE FALSE]
    /\ UNCHANGED <<assigned, ready, handoff, lock, lockStale, run, foreignRelease>>

\* Worker `review requested`: remove any Claim role; Linear moves the
\* ticket to In Review.
WorkerOpensPR(t) ==
    /\ working[t] > 0
    /\ working' = [working EXCEPT ![t] = @ - 1]
    /\ role' = [role EXCEPT ![t] = None]
    /\ status' = [status EXCEPT ![t] = "Review"]
    /\ UNCHANGED <<assigned, ready, orphanAge, reaperAge, handoff, starting, lock, lockStale, run, foreignRelease>>

\* Worker Halt: remove any Claim role, replace ready-for-agent with
\* needs-triage, apply the `halt` row (-> Todo).
WorkerHalts(t) ==
    /\ working[t] > 0
    /\ working' = [working EXCEPT ![t] = @ - 1]
    /\ role' = [role EXCEPT ![t] = None]
    /\ ready' = [ready EXCEPT ![t] = FALSE]
    /\ status' = [status EXCEPT ![t] = "Todo"]
    /\ UNCHANGED <<assigned, orphanAge, reaperAge, handoff, starting, lock, lockStale, run, foreignRelease>>

\* A Worker session dies without writing anything.
WorkerDies(t) ==
    /\ \/ /\ starting[t] > 0
          /\ starting' = [starting EXCEPT ![t] = @ - 1]
          /\ UNCHANGED working
       \/ /\ working[t] > 0
          /\ working' = [working EXCEPT ![t] = @ - 1]
          /\ UNCHANGED starting
    /\ UNCHANGED <<tracker, handoff, lock, lockStale, run, foreignRelease>>

(***************************************************************************)
(* Time                                                                    *)
(***************************************************************************)

\* The Claim passes orphan_minutes. Unless SlowWorkers, everything between
\* the claim and the Worker's start write happens before that: the Foreman
\* writes the hand-off, the driver sends it, and the Worker writes. Only a
\* death (Foreman or Worker) leaves a Claim to age into an orphan.
OrphanAges(t) ==
    /\ status[t] = "Start"
    /\ ~orphanAge[t]
    /\ \/ SlowWorkers
       \/ /\ starting[t] = 0
          /\ ~handoff[t]
          /\ \A r \in Runs : t \notin claimed[r] /\ t # cur[r]
    /\ orphanAge' = [orphanAge EXCEPT ![t] = TRUE]
    /\ UNCHANGED <<status, assigned, role, ready, reaperAge, local, run, foreignRelease>>

\* The Claim passes reaper_minutes (> orphan_minutes).
ReaperAges(t) ==
    /\ orphanAge[t]
    /\ ~reaperAge[t]
    /\ reaperAge' = [reaperAge EXCEPT ![t] = TRUE]
    /\ UNCHANGED <<status, assigned, role, ready, orphanAge, local, run, foreignRelease>>

(***************************************************************************)

RunStep(r) ==
    \/ Reconcile(r) \/ (\E t \in Tickets : Stall(r, t)) \/ ReadEligible(r)
    \/ Pick(r) \/ Assign(r) \/ Move(r) \/ Label(r) \/ Undo(r)
    \/ (\E t \in Tickets : WriteHandoff(r, t)) \/ ReadLock(r) \/ DeleteLock(r)

RunFails(r) == AssignFails(r) \/ MoveFails(r) \/ LabelFails(r) \/ ForemanDies(r)

Next ==
    \/ \E r \in Runs : StartForeman(r) \/ RunStep(r) \/ RunFails(r)
    \/ LockExpires
    \/ \E t \in Tickets :
        \/ StartWorker(t) \/ WorkerStarts(t) \/ WorkerOpensPR(t)
        \/ WorkerHalts(t) \/ WorkerDies(t) \/ OrphanAges(t) \/ ReaperAges(t)

Spec == Init /\ [][Next]_vars

\* For the liveness check: the driver keeps ticking, a live Foreman keeps
\* stepping, and time keeps passing. Failures and deaths get no fairness.
LiveSpec ==
    /\ Spec
    /\ WF_vars(\E r \in Runs : StartForeman(r))
    /\ WF_vars(LockExpires)
    /\ \A r \in Runs : WF_vars(RunStep(r))
    /\ \A t \in Tickets : WF_vars(StartWorker(t)) /\ WF_vars(OrphanAges(t)) /\ WF_vars(ReaperAges(t))

(***************************************************************************)
(* Properties                                                              *)
(***************************************************************************)

\* Live Claims for the user never exceed max_workers.
SlotBound == Cardinality(LiveClaims) <= MaxWorkers

\* No ticket ever has two Worker sessions at once.
OneWorkerPerTicket == \A t \in Tickets : Workers(t) <= 1

\* A ticket in the start status with no Claim role is either mid-Claim in a
\* live Foreman run or has a Worker on it; otherwise nothing will pick it up.
NoStrandedTicket ==
    \A t \in Tickets :
        (status[t] = "Start" /\ role[t] = None)
            => \/ Workers(t) > 0
               \/ \E r \in Runs : pc[r] \in {"label", "undo"} /\ cur[r] = t

\* No Foreman run deletes a lock that holds another run's token.
LockReleasedByOwner == ~foreignRelease

\* A live Claim with no Worker and no pending hand-off is eventually
\* requeued or stalled.
DeadClaim(t) == Live(t) /\ Workers(t) = 0 /\ ~handoff[t]
DeadClaimRepaired == \A t \in Tickets : DeadClaim(t) ~> ~DeadClaim(t)

\* Keeps the state space finite once a property has already failed.
Bounded == \A t \in Tickets : Workers(t) <= 2

\* Tickets are interchangeable, and so are run ids. Safety checks only.
Symmetry == Permutations(Tickets) \cup Permutations(Runs)
=============================================================================
