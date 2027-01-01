---
name: to-tickets
description: Break a plan, spec, or the current conversation into tracer-bullet tickets, each declaring its blocking edges, and publish them to the configured tracker. Use when a planning session should end in tickets rather than a spec, when a spec needs splitting into slices an agent can build, or when the user asks to break work down into tickets or issues.
---

# To Tickets

Break a plan, spec, or conversation into a set of **tickets** — tracer-bullet vertical slices, each declaring the tickets that **block** it.

The issue tracker and triage label vocabulary should have been provided to you. If not, tell the user to run `/setup-ph-plan`.

## Process

### 1. Gather context

Work from whatever is already in the conversation context. If the user passes a reference (a spec path, an issue number or URL) as an argument, fetch it and read its full body and comments.

### 2. Explore the codebase (optional)

If you have not already explored the codebase, do so to understand the current state of the code. Ticket titles and descriptions should use the project's domain glossary vocabulary, and respect ADRs in the area you're touching.

Look for opportunities to prefactor the code to make the implementation easier. "Make the change easy, then make the easy change."

### 3. Draft vertical slices

Break the work into **tracer bullet** tickets.

<vertical-slice-rules>

- Each slice cuts a narrow but COMPLETE path through every layer (schema, API, UI, tests) — vertical, NOT a horizontal slice of one layer
- A completed slice is demoable or verifiable on its own
- Each slice is sized to fit in a single fresh context window
- Any prefactoring should be done first

</vertical-slice-rules>

Give each ticket its **blocking edges** — the other tickets that must complete before it can start. A ticket with no blockers can start immediately.

**Wide refactors are the exception to vertical slicing.** A **wide refactor** is one mechanical change — rename a column, retype a shared symbol — whose **blast radius** fans across the whole codebase, so a single edit breaks thousands of call sites at once and no vertical slice can land green. Don't force it into a tracer bullet; sequence it as **expand–contract**. First expand: add the new form beside the old so nothing breaks. Then migrate the call sites over in batches sized by blast radius (per package, per directory), each batch its own ticket blocked by the expand, keeping CI green batch to batch because the old form still exists. Finally contract: delete the old form once no caller remains, in a ticket blocked by every migrate batch. When even the batches can't stay green alone, keep the sequence but let them share an integration branch that all block a final integrate-and-verify ticket — green is promised only there.

### 4. Quiz the user

Present the proposed breakdown as a numbered list. For each ticket, show:

- **Title**: short descriptive name
- **Blocked by**: which other tickets (if any) must complete first
- **What it delivers**: the end-to-end behavior this ticket makes work

Ask the user:

- Does the granularity feel right? (too coarse / too fine)
- Are the blocking edges correct — does each ticket only depend on tickets that genuinely gate it?
- Should any tickets be merged or split further?

Iterate until the user approves the breakdown.

### 5. Publish the tickets to the configured tracker

Publish the approved tickets. **How** depends on the tracker `/setup-ph-plan` configured — the tickets are the same either way, only the shape of the blocking edges changes:

- **Local files** → write one file per ticket under `.scratch/<feature-slug>/issues/<NN>-<slug>.md`, numbered from `01` in dependency order (blockers first). Each file's "Blocked by" lists the numbers/titles it depends on. Use the per-ticket file template below — one ticket per file, never a single combined file.
- **A real issue tracker (GitHub, Linear, …)** → publish one issue per ticket in dependency order (blockers first) so each ticket's blocking edges can reference real identifiers. Use the platform's native blocking relationship where it has one; otherwise set each ticket's "Blocked by" to the blocking issues. If the source was an existing issue, make each ticket a sub-issue of it (the tracker doc's sub-issue operation). Apply the `ready-for-agent` triage label unless instructed otherwise — the tickets are agent-grabbable by construction. Apply each ticket's Category role at creation, written the way the mapping's Category roles table says: `enhancement` for new behavior, `bug` for a slice that fixes broken behavior. Where categories are issue types, create every ticket as the tracker doc's ticket issue type, which is `enhancement`; don't set a different type.

Work the **frontier**: any ticket whose blockers are all done. For a purely linear chain that means top to bottom.

Every ticket carries its own `settled:` block naming which of the four dimensions are closed for *that ticket* — `problem`, `shape`, `approach`, `verification`. Tickets in one set often differ: the slice you argued through in detail may be settled on `shape` while its neighbor is not. An agent picks up one ticket, not the plan, so the block has to travel on each one rather than only on the spec. Where `define-done` settled `verification`, its methodology travels the same way: write it onto every ticket, below the acceptance criteria.

Domain changes travel the same way. Take the entries from the session's pending domain changes list, or from the `## Domain changes` section of the spec or brief you are splitting. Copy each entry, word for word, onto every ticket that uses it, and check that every entry reached at least one ticket. The tickets own the entries from then on. A shared entry adds no blocking edge: whichever PR merges first delivers it, and the others skip it.

Where a dimension is open because a decision ticket will close it, make that decision ticket a blocker of the ticket waiting on it. Whoever closes it edits the `settled:` block in each blocked ticket's description in place, and posts a comment there saying which dimension moved and what decided it — see the `close-or-block-the-dimension` principle.

Each ticket carries exactly one block, near the top of its description. Never post a block in a comment. If a description cannot be edited, change nothing on that ticket and tell the human.

Do NOT close or modify any parent issue.

<local-ticket-template>

# <NN> — <Ticket title>

**What to build:** the end-to-end behavior this ticket makes work, from the user's perspective — not a layer-by-layer implementation list.

**Blocked by:** the numbers/titles of the tickets that gate this one, or "None — can start immediately".

**Status:** ready-for-agent

**Category:** enhancement

```yaml
settled: [problem, shape, approach]
open: [verification]
```

- [ ] Acceptance criterion 1
- [ ] Acceptance criterion 2

## Domain changes

Each domain doc edit this ticket uses, in the format `domain-modeling` defines. Omit this section when there are none.

</local-ticket-template>

<issue-template>

```yaml
settled: [problem, shape, approach]
open: [verification]
```

## Parent

A reference to the parent issue on the tracker (if the source was an existing issue, otherwise omit this section).

## What to build

The end-to-end behavior this ticket makes work, from the user's perspective — not layer-by-layer implementation.

## Acceptance criteria

- [ ] Criterion 1
- [ ] Criterion 2

## Domain changes

Each domain doc edit this ticket uses, in the format `domain-modeling` defines. Omit this section when there are none.

## Blocked by

- A reference to each blocking ticket, or "None — can start immediately". Omit this section when blockers were set as native edges.

</issue-template>

In either form, avoid specific file paths or code snippets — they go stale fast. Exception: if a prototype produced a snippet that encodes a decision more precisely than prose can (state machine, reducer, schema, type shape), inline it and note briefly that it came from a prototype. Trim to the decision-rich parts — not a working demo, just the important bits. `## Domain changes` entries are exempt too: they name their file and hold exact text.
