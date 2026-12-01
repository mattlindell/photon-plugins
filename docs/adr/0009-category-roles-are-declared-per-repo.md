# Category roles are declared per repo

Each repo records how its tracker writes a ticket's Category role in a
**Category roles** table in `docs/agents/triage-labels.md`, beside the Claim
roles table. Skills read category values from that table and never write
`bug` or `enhancement` as literal label strings. This follows
[ADR-0005](0005-the-tracker-holds-the-claim.md), whose Claim roles carry a
per-repo "Written as" column, and borrows
[ADR-0007](0007-the-work-item-lifecycle-is-declared-per-repo.md)'s
notify-and-skip fallback for a tracker that rejects a write.

Before this, `triage` applied the labels `bug` and `enhancement` by name. That
works on a fresh GitHub repo, where both labels ship by default, and nowhere
else. Linear's defaults are `Bug`, `Feature`, and `Improvement`, and a Jira
team often records the kind of work as an issue type rather than a label. On
those trackers, triage either created a duplicate label nobody filters on, or
wrote a category the team's own views couldn't see.

## Decisions

**Two canonical roles, exactly one per triaged ticket.** The roles are `bug`
and `enhancement`. A tracker value that maps to no role, such as
`documentation`, is an extra label and never counts as the category.

**The mapping lives in the triage-labels doc, not the tracker doc.** The
Category roles table has three columns:

- **Category**: `bug` or `enhancement`.
- **Written as**: `label <name>` or `issue type <name>`.
- **Also read as**: aliases that read as the role when triage finds them on a
  ticket, for example `feature` for `enhancement`.

**Labels by default.** `setup-ph-plan` asks "Write categories as labels?" and
recommends yes. A repo writes categories as issue types only when its team
already uses types that way. On Jira, when `enhancement` is an issue type, it
must equal the tracker doc's ticket issue type (`<ISSUE_TYPE>`), so a ticket
`to-tickets` creates never contradicts its own category.

**Recategorizing edits in place.** Triage changes the label, or the issue
type field. If the tracker rejects the edit (on Jira, an incompatible workflow
or field configuration between the two types), triage leaves the ticket as it
is, flags the mismatch to the human in its triage comment, and carries on.
This is ADR-0007's rule that a status move never stops a build, applied to
categories.

**No custom fields.** `setup-ph-plan` keeps its rule of standard issue types
and no custom fields. Bug, Story, and Task are standard types, so declaring a
category as an issue type does not break it. Triage never fills a custom
field. What it found goes in the brief.

**The category is set at creation.** `to-tickets` applies a Category role to
each ticket it creates, read from the table. Where categories are issue types,
every ticket it creates is `<ISSUE_TYPE>`, and so `enhancement`. Specs carry
no triage roles, so `to-spec` applies none, not even `ready-for-agent`.
`scout` decision tickets and `intake` are exempt.

**A PR's category can live in its brief.** Where external PRs are a request
surface and categories are issue types, a PR has no issue type to set. Its
category is the brief's `**Category:**` line, which satisfies "exactly one
Category role".

## Considered options

- **A `## Categories` table in the tracker doc.** Rejected: the tracker doc
  says how to reach the tracker, and the triage-labels doc says what each role
  is written as. Categories are roles, and splitting roles across two files
  means a skill reads both to apply one.
- **A Change path column** naming how to recategorize (edit, Move, recreate).
  Rejected: every route either edits in place or fails, and a failure gets the
  same treatment everywhere. A column would record one value.
- **A Jira Move** to change an issue type the workflow can't edit in place.
  Rejected: a Move can remap the status and drop field values the target type
  lacks, and nothing restores them. That is too much to do unattended to fix a
  category.
- **A custom-field exception** so a category could be a field such as
  "Work Type". Rejected: custom fields differ per site and need admin rights
  to create, which is why `setup-ph-plan` forbids them. Claim roles allow a
  field because the Foreman needs a queryable state. A category does not.

## Consequences

- **This repo writes `enhancement` as `improvement`.** On Linear, `bug` is
  the label `bug`, `enhancement` is `improvement` and also reads `feature`,
  and `documentation` is an extra label.
- **A rejected recategorization costs a comment, not a stuck triage.** The
  ticket keeps its old category until a human changes it.
- **Live tracker behavior is seed text until someone runs it.** Only the
  shape of the tables is checked in CI.
