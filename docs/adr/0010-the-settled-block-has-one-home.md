# The settled block has one home, and triage settles what it closed

A ticket carries exactly one `settled:` block, near the top of its
description. Whoever changes the Dimension state edits that block in place
and posts a comment saying what changed and why. Triage settles every
Dimension its own record can cite a decision for, not only `problem`.

Before this, the block could live in three places: the ticket body, a triage
comment, or a later comment from whoever closed a Decision ticket. `dispatch`
told builders the triage block "often lives in one [comment] rather than in
the ticket body", so a builder had to read every comment and guess which
block was current. Triage was told to write `settled: [problem]` and "not
claim more than triage actually closed", even when its own grilling step had
recorded the maintainer's choice of structure or build path. Those tickets
reached `ph-build` priced as though the shape and approach were unknown, which
is the cost failure Proportional rigor exists to prevent.

## Decisions

**1. Evidence, not size.** Triage marks `problem` settled when a ticket
reaches `ready-for-agent`. It may also mark `shape` or `approach` settled, but
only when the triage record holds the decision that closed it: a maintainer
choice recorded during triage's grilling step, or acceptance criteria that pin
the structure or build path. Each Dimension beyond `problem` gets a one-line
justification under the block that cites that decision. With no citable
decision, the Dimension stays open. How small the ticket looks is not
evidence.

**2. Triage never settles `verification` itself.** When triage has settled
`problem`, `shape`, and `approach`, it hands off to `define-done` in the same
session. `define-done` settles `verification` and writes the methodology.

**3. One home.** The block sits near the top of the ticket's description.
Whoever changes the Dimension state edits that block in place and posts a
comment that says what changed and why, for example
`shape: open → settled`, citing the decision. This applies to triage, to the
closer of a Decision ticket, and to a Halt. The comment carries no YAML block.
A change may narrow the block as well as widen it. When the description
cannot be edited, the writer changes nothing, flags it to the human, and
carries on.

**4. Readers read the description.** `dispatch` reads the block in the
description. A YAML block found only in a comment is legacy, and `dispatch`
uses it only when the description has none.

**5. A Halt that finds a Dimension was never settled narrows the block.** When
an unattended ticket run halts because a Dimension was not actually settled,
it moves that Dimension back to `open` under rule 3. The three causes are an
unsettled One-way door, a collision with a live ADR, and a wrong problem
statement (rule 6). A Halt for any other
reason, such as a ticket too big for one session, leaves the block alone.

**6. Builders don't recategorize.** A `ph-build` run that finds the ticket's
Category role is wrong, such as a `bug` that is really an `enhancement`,
builds it anyway when the work is still settled. It notes the recategorization
in the PR body and in a ticket comment for triage. When the problem statement
itself was wrong, the run halts under rule 5 and narrows `problem`.

## Alternatives rejected

- **Latest comment wins.** Each writer posts a fresh block in a comment, and
  readers take the newest one. It needs no description edits, but a reader
  must scan every comment, a stray quoted block can win by accident, and
  nothing shows which block a builder actually read.
- **A description block mirrored from comments.** Writers post blocks in
  comments and also copy them into the description. That keeps two records
  that drift the first time a writer updates one and forgets the other, and
  readers are back to deciding which one to trust.

## Consequences

- **A builder reads one place.** The description block is the Rigor signal.
  The comment trail is the history of how it got there.
- **Every change has a reason on record.** The change comment says which
  Dimension moved and cites the decision, so a reviewer can audit the block
  without a YAML diff.
- **Triage can price work cheaper.** A triaged ticket whose grilling settled
  structure and build path reaches `ph-build` with those Dimensions settled,
  and `define-done` can close the fourth in the same session.
- **A Halt can widen the work.** A narrowed block sends the ticket back to
  triage with the Dimension it lacked named, instead of leaving a false
  `settled` for the next run to trip on.
- **Old tickets still work.** A ticket whose only block is in a comment still
  carries a Rigor signal, read as legacy.
