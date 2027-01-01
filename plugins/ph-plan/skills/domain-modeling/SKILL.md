---
name: domain-modeling
description: Build and sharpen a project's domain model. Use when the user wants to pin down domain terminology or a ubiquitous language, record an architectural decision, or when another skill needs to maintain the domain model.
---

# Domain Modeling

Actively build and sharpen the project's domain model as you design. This is the *active* discipline — challenging terms, inventing edge-case scenarios, and wording the glossary entries and decisions the moment they crystallize. (Merely *reading* `CONTEXT.md` for vocabulary is not this skill — that's a one-line habit any skill can do. This skill is for when you're changing the model, not just consuming it.)

## File structure

Most repos have a single context:

```text
/
├── CONTEXT.md
├── docs/
│   └── adr/
│       ├── 0001-event-sourced-orders.md
│       └── 0002-postgres-for-write-model.md
└── src/
```

If a `CONTEXT-MAP.md` exists at the root, the repo has multiple contexts. The map points to where each one lives:

```text
/
├── CONTEXT-MAP.md
├── docs/
│   └── adr/                          ← system-wide decisions
├── src/
│   ├── ordering/
│   │   ├── CONTEXT.md
│   │   └── docs/adr/                 ← context-specific decisions
│   └── billing/
│       ├── CONTEXT.md
│       └── docs/adr/
```

Create files lazily — only when you have something to write. If no `CONTEXT.md` exists, create one when the first term is resolved. If no `docs/adr/` exists, create it when the first ADR is written.

## Defer by default

Settle the exact text of every domain doc edit in the session. Where that text goes depends on the mode:

- **Deferred** is the default. Leave `CONTEXT.md`, `CONTEXT-MAP.md`, and the ADRs as they are, and add the edit to the **pending domain changes** list. `ph-build` applies it in the PR of the ticket that uses it.
- **Inline** writes the file as each edit settles. Use it only when the user opts in during the session, or to bootstrap a repo that had no `CONTEXT.md` when the session started. A request to record a term or a decision is not an opt-in. A request to write the file now is.

### The pending list

Add each edit in its final wording as soon as it settles. Restate the list next to the `settled:` block whenever either one changes.

### The `## Domain changes` section

When the session writes an agent brief, a spec, or tickets, the list becomes a `## Domain changes` section there. Leave the section out when the list is empty. Each entry names its file and where the text goes, then gives the exact text in a fenced block:

````markdown
## Domain changes

`CONTEXT.md`: add under Language

```markdown
**Backorder**:
An Order accepted while at least one of its items is out of stock.
_Avoid_: Preorder, pending order
```

`CONTEXT.md`: **Shipment** (replaces **Delivery**)

```markdown
**Shipment**:
One parcel sent to a Customer. An Order may have several.
_Avoid_: Delivery, package
```

`docs/adr/NNNN-accept-backorders.md`: new ADR

```markdown
# Accept backorders at checkout

{the full ADR text}
```
````

Write a glossary entry in the format its `CONTEXT.md` already uses.

To change a term the glossary already has, mark the entry `**<new term>** (replaces **<old term>**)` and give only the new text. Use the same name twice when the wording changes and the name doesn't. Without the marker, `ph-build` treats the difference as a conflict and keeps the existing entry.

Leave an ADR's number as a literal `NNNN`, in its filename and in any link to it. `ph-build` assigns the number when it applies the ADR.

A ticket closed without being built takes its entries with it. When the session ends with pending edits for live work and no brief, spec, or ticket to carry them, show the user the list and offer to write it inline.

## During the session

### Challenge against the glossary

When the user uses a term that conflicts with the existing language in `CONTEXT.md`, call it out immediately. "Your glossary defines 'cancellation' as X, but you seem to mean Y — which is it?"

### Sharpen fuzzy language

When the user uses vague or overloaded terms, propose a precise canonical term. "You're saying 'account' — do you mean the Customer or the User? Those are different things."

### Discuss concrete scenarios

When domain relationships are being discussed, stress-test them with specific scenarios. Invent scenarios that probe edge cases and force the user to be precise about the boundaries between concepts.

### Cross-reference with code

When the user states how something works, check whether the code agrees. If you find a contradiction, surface it: "Your code cancels entire Orders, but you just said partial cancellation is possible — which is right?"

### Word each entry as its term resolves

When a term is resolved, word its entry before you move on, then put it where [the mode](#defer-by-default) says. Don't batch these up — capture them as they happen. Use the format in [references/CONTEXT-FORMAT.md](references/CONTEXT-FORMAT.md).

`CONTEXT.md` should be totally devoid of implementation details. Do not treat `CONTEXT.md` as a spec, a scratch pad, or a repository for implementation decisions. It is a glossary and nothing else.

### Offer ADRs sparingly

Only offer to create an ADR when all three are true:

1. **Hard to reverse** — the cost of changing your mind later is meaningful
2. **Surprising without context** — a future reader will wonder "why did they do it this way?"
3. **The result of a real trade-off** — there were genuine alternatives and you picked one for specific reasons

If any of the three is missing, skip the ADR. Use the format in [references/ADR-FORMAT.md](references/ADR-FORMAT.md).
