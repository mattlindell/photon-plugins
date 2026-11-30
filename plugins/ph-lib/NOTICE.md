# NOTICE

All fourteen skills in `ph-lib` derive from MIT-licensed upstream work. All
upstream copyright notices and license terms are preserved.

Eight are forked from [pstack-claude](https://github.com/michael-denyer/pstack-claude)
at `a0a531f` (v0.9.27), Michael Denyer's port of
Lauren Tan's (poteto) Cursor `pstack` plus skills from Cursor's `cursor-team-kit`.
The other six derive from [Matt Pocock's skills](https://github.com/mattpocock/skills).

This is a hard fork. We carry none of upstream's sync tooling
([ADR-0001](../../docs/adr/0001-fork-pstack-rather-than-depend-on-it.md));
we port upstream changes by hand at each sync review. Each skill carries a lineage
state, defined in
[ADR-0004](../../docs/adr/0004-lineage-states-for-upstream-derived-skills.md):
**tracked** skills are synced at each review, **derived** skills keep their
lineage but are no longer synced. Each upstream's current Pin is in
[UPSTREAMS.md](../../UPSTREAMS.md).

## Upstream sources

Each lineage table's heading is the upstream's name in `upstreams.json`.
Upstream paths are relative to each upstream repository's root. Every
pstack-claude path sits under `plugins/pstack/`, shortened to `…/` below.

### pstack-claude

| Skill | Original source | pstack-claude path | Copyright | License | State |
| --- | --- | --- | --- | --- | --- |
| `skills/primitives/unslop/` | cursor/plugins/pstack | `…/skills/unslop/` | (c) 2026 Lauren Tan | MIT — [LICENSE-pstack](../../LICENSE-pstack) | tracked |
| `skills/primitives/technical-writing/` | cursor/plugins/pstack | `…/skills/technical-writing/` | (c) 2026 Lauren Tan | MIT — [LICENSE-pstack](../../LICENSE-pstack) | tracked |
| `skills/operator-tools/automate-me/` | cursor/plugins/pstack | `…/skills/automate-me/` | (c) 2026 Lauren Tan | MIT — [LICENSE-pstack](../../LICENSE-pstack) | tracked |
| `skills/operator-tools/bro/` | cursor/plugins/pstack | `…/skills/bro/` | (c) 2026 Lauren Tan | MIT — [LICENSE-pstack](../../LICENSE-pstack) | tracked |
| `skills/operator-tools/recall/` | cursor/plugins/pstack | `…/skills/recall/` | (c) 2026 Lauren Tan | MIT — [LICENSE-pstack](../../LICENSE-pstack) | tracked |
| `skills/operator-tools/reflect/` | cursor/plugins/pstack | `…/skills/reflect/` | (c) 2026 Lauren Tan | MIT — [LICENSE-pstack](../../LICENSE-pstack) | tracked |
| `skills/operator-tools/sitrep/` | cursor/plugins/pstack | `…/skills/ketchup/` | (c) 2026 Lauren Tan | MIT — [LICENSE-pstack](../../LICENSE-pstack) | tracked |
| `skills/operator-tools/what-did-i-get-done/` | cursor/plugins/cursor-team-kit | `…/skills/what-did-i-get-done/` | (c) 2026 Cursor | MIT — [LICENSE-cursor-team-kit](../../LICENSE-cursor-team-kit) | tracked |

`recall` does not appear in upstream's own NOTICE tables, but `CHANGES.md`
documents it as an import with a transcript-path substitution applied. It is
attributed to Lauren Tan here on that basis.

Port-authored changes from pstack-claude synced into `reflect`, `recall`, and
`automate-me` (the transcript-directory helper and its callers) are (c) 2026
Michael Denyer, MIT — [LICENSE-pstack](../../LICENSE-pstack).

### pocock-skills

`codebase-design`, `writing-for-agents`, `caveman`, `handoff`, `teach`, and
`wait-what` are (c) 2026 Matt Pocock, MIT —
[LICENSE-pocock-skills](../../LICENSE-pocock-skills). They were moved here from
the `technical-director` plugin, whose skills were all taken from Pocock's
repository, and have since been edited in this repository.

| Skill | Upstream | State |
| --- | --- | --- |
| `skills/primitives/codebase-design/` | `skills/engineering/codebase-design/` | tracked |
| `skills/primitives/writing-for-agents/` | `skills/productivity/writing-for-agents/` | tracked |
| `skills/operator-tools/caveman/` | `skills/productivity/caveman/` | **derived**, forked from `0a4b767` |
| `skills/operator-tools/handoff/` | `skills/productivity/handoff/` | tracked |
| `skills/operator-tools/teach/` | `skills/productivity/teach/` | tracked |
| `skills/operator-tools/wait-what/` | `skills/productivity/wait-what/` | tracked |

`caveman` is derived because upstream deleted it in `7d3ada9` (2026-05-31), so
there is nothing left to sync against. `0a4b767` is the last upstream commit
that carries it.

## Modifications

Per the MIT license, modifications are permitted. Changes to the imported skills
in this plugin:

- Frontmatter: four of the five imported operator tools gained
  `disable-model-invocation: true`, and their descriptions were rewritten as
  human-facing one-liners with trigger lists stripped, per this repository's
  convention for user-invoked skills. `sitrep` also gained
  `disable-model-invocation: true`, but keeps upstream's description with only
  the command renamed, so it stays a clean port. `reflect` stays model-invocable
  with upstream's description, because it spawns no agents
  ([ADR-0008](../../docs/adr/0008-human-only-reach-gates-fan-out.md)).
- `reflect`: runs in the main thread with no agents, as upstream does. It
  keeps the structural-enforcement check and the approval gate as numbered
  steps of their own, and keeps routing substantive edits and description
  tuning to `plugin-dev:skill-development`, which upstream dropped. Upstream's
  rule against editing a skill under `plugins/cache/` is generalized from
  pstack to any plugin.
- `automate-me`: its pointer to the `poteto-mode` skill, which this fork does not
  carry, was redirected to `writing-for-agents`.
- `automate-me`, `reflect`: Codex platform-mapping links were removed; the
  referenced file is not part of this fork.
- `sitrep`: renamed from upstream `ketchup`, with its two self-references
  updated. It adds one section, "Where the pictures go", and its
  `references/HTML-PAGE.md` scaffold, which put a sitrep's visuals on a scratch
  HTML page under `.audit/` because a terminal cannot render them. The rest of
  the body is upstream's, so upstream changes still port to it.
- Portability sidecars (`agents/openai.yaml`) were added to all eight.
- Layout: companion files that Pocock's upstream keeps beside `SKILL.md` live in
  each skill's `references/` directory here, under their upstream filenames:
  `codebase-design`'s `DEEPENING.md` and `DESIGN-IT-TWICE.md`,
  `writing-for-agents`' `SKILL-MECHANICS.md`, and `teach`'s four `*-FORMAT.md`
  files. Port upstream changes to them at the new path.
