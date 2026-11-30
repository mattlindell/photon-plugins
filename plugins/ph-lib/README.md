# ph-lib

Shared library for the photon plugins. Fourteen skills in two sections.

**This plugin is not a hat.** Every other plugin in this marketplace corresponds
to a role someone is wearing. `ph-lib` does not — nobody installs it because of
the work they are doing. They install it because `ph-plan` and `ph-build` require
it. See [ADR-0002](../../docs/adr/0002-ph-lib-is-a-library-not-a-hat.md).

## Membership

Two sections, two tests. A skill that satisfies neither does not belong here —
that rule is the whole difference between a library and a junk drawer.

**Primitives** — another plugin's router references this, so `ph-build` and
`ph-plan` are broken without it.

**Operator tools** — you invoke this directly. It acts on the conversation or on
the agent system, never on a work product.

## Primitives (4)

| Skill | Invocation | What it does |
| --- | --- | --- |
| `codebase-design` | model | Shared vocabulary for designing deep modules. Referenced by `ph-build:tdd` and `ph-plan:improve-codebase-architecture` |
| `technical-writing` | model | Layered standard for docs, RFCs, PR descriptions, commit messages |
| `unslop` | model | Cut AI tells from any writing. Referenced by both routers |
| `writing-for-agents` | model | Writing SKILL.md, AGENTS.md, and any doc an agent reaches through a pointer |

## Operator tools (10)

All user-invoked except `reflect` — type `/ph-lib:<name>`. `reflect` runs in the
main thread with no subagents, so it is also model-invocable when you say "reflect"
([ADR-0008](../../docs/adr/0008-human-only-reach-gates-fan-out.md)).

| Skill | What it does |
| --- | --- |
| `automate-me` | Draft or revise a personal `-mode` skill that captures how you work |
| `bro` | Restate the last message in plain human language |
| `caveman` | Compress agent verbosity |
| `handoff` | Compact the conversation into a handoff document for another agent |
| `recall` | Rebuild your recent working context into a current-state brief |
| `reflect` | Mine the active transcript and route learnings to concrete skill edits |
| `sitrep` | Catch up on what changed in this chat and what waits on you, with pictures on a scratch HTML page |
| `teach` | Build a durable learning curriculum within this workspace |
| `wait-what` | That last message did not land — re-pitch it |
| `what-did-i-get-done` | Summarize your authored commits over a period |

## Dependency direction

`ph-plan` and `ph-build` depend on `ph-lib`. **`ph-lib` depends on nothing.**

Claude Code has no plugin dependency mechanism — `plugin.json` has no
`dependencies` field — so the requirement is enforced at runtime by `ph-build`'s
`SessionStart` hook, which degrades loudly when `ph-lib` is missing.

The library never depends on a consumer. `recall` runs its own sweep of the
shared record, one investigator per source. `reflect` points at `ph-build`'s
`principle-encode-lessons-in-structure` as further reading and works without it.

## Structure

```text
ph-lib/
  .claude-plugin/plugin.json
  NOTICE.md                       — upstream attribution
  skills/
    primitives/                   — 4 skills, model-invocable
    operator-tools/               — 10 skills, user-invoked except reflect
```

Each skill carries an `agents/openai.yaml` portability sidecar.

## Attribution

Every skill derives from MIT-licensed upstream work: eight from pstack-claude
(Lauren Tan, Cursor, and Michael Denyer) and six from Matt Pocock's skills. See
[NOTICE.md](NOTICE.md), and the license files at the repository root.
