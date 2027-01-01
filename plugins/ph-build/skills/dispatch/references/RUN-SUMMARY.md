# Run summary

When a `dispatch` run working on a known ticket is completely done, the top-level agent posts one Run summary comment on that ticket. Use the comment workflow in `docs/agents/issue-tracker.md`.

## Which runs post

- Post for any `dispatch` run working on a known ticket: a bare ticket reference, a Foreman Worker, work started from prose that names the ticket, or a run that ends without a PR, such as an investigation.
- Post nothing for a run with no ticket, and never create a ticket to comment on.
- `ph-plan` sessions, and skills run outside `dispatch` such as a standalone `/babysit`, do not post a Run summary.

## When it posts

Post only when the run is completely done: the playbook has reached its end, nothing the run started is still live (subagents, watchers, loops, background commands), and the only step left is the final reply.

- If the run is babysitting a PR, hold the comment until the babysit ends. If the session dies first, the comment is lost. That is accepted.
- If the run pauses or ends a turn with a question to the user, post nothing.
- If later work makes the last summary wrong or incomplete, post a new comment when that work is done. Never edit the old comment. Answering a question or fixing a typo posts nothing.

## Who posts, and where

Only the top-level orchestrating agent posts, never a subagent.

Post on each ticket the run was asked to work on, covering only that ticket's part. Tickets that are only mentioned or linked get nothing.

## What it says

Write the delta from the PR, not a copy of it:

```markdown
Added retry backoff to the sync client. PR #123 is open for review.

- **Not done:** the 429 case; the sandbox can't produce one.
- **Decided:** read "retry" as per-request, not per-batch.
- **Found:** 3 tests in `billing/` already failed before this change.
- **Pending:** confirm the 30-second ceiling.
```

- Start with the outcome line. Do not add a heading or a "Run summary" opener.
- Only the first line is required. State the outcome and link the PR if there is one. Never imply that the work has shipped.
- Omit any bullet that has nothing to say. Never write "None."
- When a run opens no PR, put the answer first, in up to a short paragraph.
- Aim for about 10 lines at most. Treat this as a guideline, not a hard cap.
- Never include secrets, customer data, or local paths. Other people may read the tracker.

## Halts, Stalls, and Category notes

- A Halt's or Stall's existing comment is that run's Run summary. Never post a second comment for the same run.
- Keep the required Halt or Stall content (the blocker, or what broke and what fixes it), and use the bullets above for partial work, such as a pushed branch.
- Put any note about a wrong Category role inside the Run summary instead of posting a separate comment. Keep the note in the PR body too.

## When posting fails

Treat a failed post like a failed status move: it never changes the run's result, and it is neither a Halt nor a Stall.

- When posting succeeds, link the comment in the final reply.
- When posting fails, state in the final reply that the comment failed and include the comment text.

## Turning it off

Run summaries are on by default.

- A repo turns them off by adding an optional `## Run summary` section to `docs/agents/issue-tracker.md` that says `Off`.
- If `docs/agents/issue-tracker.md` has no `## Run summary` section, treat it as on.
- If the section exists but is unclear, treat it as off.
- Off applies only to successful runs. Halt and Stall comments still post.
