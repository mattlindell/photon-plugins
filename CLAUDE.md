# photon-plugins

Claude Code plugin marketplace — reusable agents, skills, and commands distributed as git-based plugins.

## Project Structure

```text
.claude-plugin/marketplace.json  — marketplace metadata and plugin registry
plugins/
  ph-plan/                       — middle-down planning: intake, grilling, domain modeling, scout, triage, to-spec/to-tickets, define-done + 6 principles
  ph-build/                      — unattended implementation, forked from pstack: dispatch router, playbooks, tdd, code-review + 24 principles + 3 agents + SessionStart hook
  ph-lib/                        — shared library: 4 primitives that ph-plan/ph-build require, 9 operator tools. Not a hat
  ph-lead/                       — engineering leadership and people management (24 skills + router)
  ph-pm/                         — Jira, Confluence, Atlassian admin/templates, scrum, portfolio, meeting analysis, team comms (bundles the Atlassian MCP)
  ph-php/                        — WordPress, Laravel, Sage, WooCommerce, CI3 (skills + commands)
  ph-npo/                        — nonprofit operations (org profile, grants, budgets, donor comms, social media, volunteers, Givebutter)
  product-team/                  — unregistered, awaiting cleanup
```

Each plugin follows this structure:

```text
plugin-name/
  .claude-plugin/plugin.json                 — plugin metadata (name, version, description, author)
  agents/                                    — plugin-level agents with YAML frontmatter (name, description, model, color); auto-discovered, never listed in plugin.json
  skills/skill-name/SKILL.md                 — implementation patterns with YAML frontmatter (name, description)
  skills/<category>/skill-name/SKILL.md      — skills may be grouped under a category folder (see ph-lib, ph-build)
  skills/<...>/skill-name/references/        — companion files SKILL.md points to (see Naming)
  skills/<...>/skill-name/agents/openai.yaml — optional portability sidecar (see below)
  commands/command-name.md                   — interactive scaffolding workflows (no frontmatter)
```

Skill category folders (e.g. `skills/engineering/`, `skills/productivity/`) are optional. When used, each category folder should contain a `README.md` listing its skills. Claude Code discovers skills regardless of nesting depth.

## Seams

One plugin per **hat** — the role someone is wearing when they install it — with
one deliberate exception, `ph-lib`, which is a library other plugins require.
See [ADR-0002](docs/adr/0002-ph-lib-is-a-library-not-a-hat.md).

The two development plugins split on **harness**, not phase. `ph-plan` is
interactive and its skills block on the human; `ph-build` is unattended and its
skills proceed. Rules that look contradictory across them are usually the same
rule correctly inverted. The handoff is a written `settled:` block naming which
of the four dimensions (`problem`, `shape`, `approach`, `verification`) are
closed — that is what lets `ph-build` price work by what is still unknown.

Vocabulary is defined in [CONTEXT.md](CONTEXT.md). Do not add implementation
decisions there; those go in `docs/adr/`.

## Checks

```bash
python scripts/validate-marketplace.py              # registry vs disk, pinned arrays, manifest traps, flat companion files, unknown SKILL.md keys
python scripts/lint-links.py --exclude product-team # relative links, heading anchors, backtick paths, skill refs in docs/
python scripts/lint-handoffs.py                     # no Handoff into a human-only skill
python scripts/lint-upstreams.py                    # upstreams.json vs UPSTREAMS.md vs NOTICE lineage; --apply regenerates the Pin table
python scripts/lint-lifecycle.py                    # Work item lifecycle tables: this repo's tracker doc and setup-ph-plan seeds
python scripts/lint-roles.py                        # Category and Claim role tables: this repo's triage-labels doc and the setup-ph-plan seed
python scripts/bump-versions.py --worktree          # semver floor for what you changed
```

All seven run in CI on every PR (`.github/workflows/checks.yml`), alongside
`ruff check`, `ruff format --check`, `basedpyright` over `scripts/` and
`.claude/skills/`, the repo-check tests, and the plugin and repo-local skill
Python tests (see Script tests).

The scripts are typed and must stay clean at both. `pyproject.toml` holds the
config so Zed and CI agree; `scripts/_manifest.py` carries the TypedDicts for
the manifests so JSON is shaped once at the boundary rather than leaking `Any`
through every caller, and `scripts/_markdown.py` reads frontmatter, skips
fenced code, and finds the table under a heading the same way for every check.

```bash
uvx ruff check scripts/ .claude/skills/ && uvx ruff format scripts/ .claude/skills/ && basedpyright
```

Run the seven repo checks before any commit that touches plugin structure.
`lint-links.py` matters most after a rename — a renamed heading silently orphans every anchor
pointing at it, which is how two bugs shipped during the reorganization. It also checks
backtick-quoted paths such as `` `playbooks/feature.md` ``, but only when the first segment is
a directory beside the file, at its skill root, or at its plugin root; anything else is taken to
name a file the consumer owns. Bare filenames go uncaught, and so does deleting the whole
directory a path starts with.

Under `docs/`, it also checks skill and slash-command references against `plugins/`:
`plugin:skill` or `/plugin:skill` anywhere outside a code fence, and a bare `/name` when it
starts a backtick span. A skill counts only when `marketplace.json` registers its plugin, so
`product-team` skills fail. It skips a prefix that isn't a directory under `plugins/`, such as
`pstack:tdd`, so a renamed plugin goes uncaught. A bare `/name` also passes when it's one of
Claude Code's built-in commands, listed in `BUILTIN_COMMANDS`. A bare `/name` in prose without
backticks goes unchecked, so write commands in backticks.

`lint-links.py` reports 5 pre-existing failures in `product-team`, which is
unregistered and awaiting cleanup — hence the `--exclude`. Drop the flag once
that plugin is fixed.

`lint-upstreams.py` holds `upstreams.json`, the record of each upstream's Pin and
Sync log ([ADR-0006](docs/adr/0006-upstream-record.md)), against the human view in
`UPSTREAMS.md` and the lineage tables in each `NOTICE.md`. A NOTICE never restates a
Pin; each lineage table sits under a heading naming its upstream as the record does.
After editing the record, run it with `--apply` to regenerate the Pin table.
A Sync review itself runs through `/sync-upstream <name>`, a repo-local skill in
`.claude/skills/` that ships in no plugin. `scripts/_lineage.py` parses the
NOTICE lineage tables for both.

`lint-handoffs.py`'s allowlist is empty. An entry exempts a caller that still
hands off to a human-only skill, and a stale entry fails the check.

`lint-lifecycle.py` holds every `## Work item lifecycle` table to the contract in
[ADR-0007](docs/adr/0007-the-work-item-lifecycle-is-declared-per-repo.md): columns
Event, Actor, and Action; exactly one row each for `start`, `review requested`,
`PR merged`, and `halt`; and an actor of `agent`, `automation`, or `none`. This
repo's `docs/agents/issue-tracker.md` and every `setup-ph-plan`
`issue-tracker-*.md` seed must carry the table.

`lint-roles.py` holds the role tables in `triage-labels.md` to their contracts.
`## Category roles` follows
[ADR-0009](docs/adr/0009-category-roles-are-declared-per-repo.md): columns
Category, Written as, and Also read as; exactly one row each for `bug` and
`enhancement`; and every Written as value is `label <name>` or
`issue type <name>`. `## Claim roles` keeps columns Claim role, Written as, and
Meaning, with exactly one row each for `agent-claimed`, `agent-working`, and
`agent-stalled`. This repo's `docs/agents/triage-labels.md` and the
`setup-ph-plan` `triage-labels.md` seed must carry Category roles. The seed must
also carry Claim roles. The repo doc may omit that section, because a repo
without it writes each Claim role as a plain label, but a table it does carry
must keep the shape.

### Script tests

Scripts that ship inside a plugin are tested with `bun test`, or with stdlib
`unittest` when the script is Python. **Each test lives
beside the script it covers, inside the skill that owns it** — never in a
repo-level `tests/` directory. Removing a skill then removes its tests with it,
so nothing is left orphaned. Test helpers follow the `*.test-helper.*` naming;
a helper two plugins need is copied into each, because plugins install
separately and cannot import across each other.

```bash
bun test --timeout 30000 plugins/   # every suite; CI runs the same command
```

`watch-pr`'s suites need `node_modules` in `plugins/ph-build/skills/dispatch/scripts/`.
Without it, `cli.test.ts` and `cli.port.test.ts` fail to load with
`Cannot find package 'commander'`. On the maintainer's machine, Kepler runs
`scripts/kepler/setup-worktree.ps1` whenever it creates a worktree. The script copies
`node_modules` and `docs/agents/*.local.*` from the source checkout, and runs
`bun install` when the lockfiles differ. Anywhere else, run
`bun install --frozen-lockfile` in that folder, as CI does.

**Known Windows failures — expected, do not report them.** CI runs on Linux,
where every suite passes. On Windows, about 32 tests fail in these four files and
nowhere else:

| File | Why it fails on Windows |
| --- | --- |
| `watch-pr/transport.test.ts` | The fake `gh` is an extensionless `#!` script, which Windows cannot execute |
| `watch-pr/cloud-reader.test.ts` | Same fake-`gh` shebang |
| `watch-pr/github.test.ts` | Same, in the cases that write a fake `gh` (fork identity, stack discovery) |
| `worktree-audit.test.mjs` | Cases exceed the 30-second timeout because each spawns dozens of `git` processes; cleanup can also hit `EBUSY` |

The full run takes about ten minutes on Windows, so run it in the background.
Ignore failures in those files when the change does not touch them. A failure in
any other file, a load error, or any failure in CI is real.

A Python script's test sits beside it as `test_<script>.py`. Plugin and skill
folders are hyphenated, so they cannot be packages, and a single `unittest`
run from `plugins/` finds nothing. Run discovery in each folder that holds a
test, as CI does:

```bash
find plugins .claude/skills -name 'test_*.py' -exec dirname {} \; | sort -u |
  while read -r dir; do python -m unittest discover -s "$dir" || exit 1; done
```

The repo checks in `scripts/` don't ship in a plugin, so they use stdlib
`unittest` instead, with each test beside its check as `scripts/test_<check>.py`.

```bash
python -m unittest discover -s scripts
```

### CI

`.github/workflows/checks.yml` is the only workflow. **Every action is pinned to
a commit SHA with the version in a trailing comment**, not to a tag — a tag is
mutable, so `@v7` is a promise the upstream owner can silently rewrite.

```yaml
- uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
```

Dependabot (`.github/dependabot.yml`) bumps the SHA and the comment together
each month, so pinning does not mean going stale. Resolve a tag to its commit
SHA — dereferenced, since annotated tags point at a tag object — with:

```bash
gh api repos/actions/checkout/commits/v7.0.1 --jq .sha
```

Lint tooling is version-pinned in the workflow for the same reason. Bump it
alongside whatever you use locally so CI and the editor never disagree.

### Versioning

Bumps are derived from **structure, not diff size**. A one-line change can be
breaking (adding `disable-model-invocation` removes the model's reach) while a
500-line deletion in a reference file is a patch.

| Change | Bump |
| --- | --- |
| Skill or plugin removed or renamed; skill `name:` changed; `disable-model-invocation` added; agent or command removed | **major** |
| Skill, plugin, agent, or command added; `disable-model-invocation` removed | **minor** |
| Everything else | **patch** |

A `feat:` commit or a `!` / `BREAKING CHANGE:` footer can raise that floor but
never lower it. The check only requires the committed version to be **at or
above** the floor, so bumping higher — or pre-bumping locally — always passes.

CI **blocks** on a missing major and warns on the rest: a removed or renamed
skill is unambiguous and actually breaks someone, while minor-versus-patch
carries real judgment. Fix any complaint with
`python scripts/bump-versions.py --apply`, which writes `plugin.json` and the
matching `marketplace.json` entry together so the two cannot drift.

## Conventions

### Frontmatter

- **Agents** require `name`, `description`, `model` in YAML frontmatter
- **Skills** require `name`, `description` in YAML frontmatter (max 1024 chars). What belongs in it depends on how the skill is invoked:
  - **Model-invoked** (no `disable-model-invocation`) — the description is the skill's always-loaded context pointer, so it must carry trigger conditions. House style is a short identity clause, then the triggers: `Test-driven development. Use when the user wants to build features or fix bugs test-first…`. One trigger per distinct branch; collapse synonyms that rename a single branch.
  - **User-invoked** (`disable-model-invocation: true`) — the description is human-facing only. Write a one-line summary with trigger lists **stripped**: nothing but the human can invoke the skill, so triggers are dead weight in every context window.

  See `ph-lib`'s `writing-for-agents` skill (and its `references/SKILL-MECHANICS.md`) for the reasoning behind both.
- **Commands** use no frontmatter — they start with a markdown heading and prose instructions
- `disable-model-invocation: true` on a skill makes it user-invoked only (typed as `/skill-name`); omit it when the description carries enough trigger phrasing for the model to reach for the skill on its own

### Portability Sidecars (`agents/openai.yaml`)

A skill may carry an `agents/openai.yaml` alongside its `SKILL.md` so the same folder can be consumed by an OpenAI-based agent harness. Claude Code ignores the file.

Coverage is currently partial, and that is a known gap rather than a rule: `ph-lib` 14/14, `ph-plan` 12/19, `ph-build` 28/62, `ph-lead` 0/24, `ph-php` 4/16. The skills that have one are those carried over from the old `technical-director`, plus the four `ph-php` decision skills; the rest were added as their skills were touched. Most pstack forks and principle leaves still lack one. Add a sidecar when you touch a skill that lacks one.

**Two unrelated things are both called `agents/`.** A plugin-level `agents/` holds Claude Code agents (`.md` with `name`/`description`/`model`); a skill-level `skills/<...>/<skill>/agents/` holds only the `openai.yaml` sidecar. `ph-build` has both.

```yaml
interface:
  display_name: "Ask Matt"
  short_description: "Find the right skill or workflow"
policy:
  allow_implicit_invocation: false # mirrors disable-model-invocation: true
```

**IMPORTANT: `policy.allow_implicit_invocation: false` and `disable-model-invocation: true` must agree.** When a skill has a sidecar and you change one flag, change the other — omit the whole `policy` block for model-invocable skills.

### Naming

- Directories: kebab-case
- Files carrying data or seed content: kebab-case (`issue-tracker-github.md`, `triage-labels.md`)
- **Companion files live in the skill's `references/` directory**, whatever their case. `SKILL.md` is the only markdown file at a skill's root, and `validate-marketplace.py` fails on any other.
- **Reference companions to a `SKILL.md` are UPPERCASE**: `DEEPENING.md`, `ADR-FORMAT.md`, `PHASE-BOUNDARIES.md`, `SKILL-MECHANICS.md`, and the leadership set (`INTAKE`, `WORKFLOW`, `TEMPLATES`, `CHECKLISTS`, `RUBRIC`). The case is the signal — uppercase means "reference reached by a pointer from `SKILL.md`", which is why it doesn't follow the kebab-case rule above. A few lowercase companions predate the convention (`tdd`'s `tests.md` and `mocking.md`); the directory, not the case, is what locates them.
- Skill content that exceeds ~500 lines should split into `SKILL.md` (overview) + an uppercase reference file in `references/`
- Utility scripts go in a `scripts/` subdirectory within the skill

### Plugin Registry

**IMPORTANT: In `plugin.json`, `repository` must be a string URL, never an object.** The `{"type": "git", "url": "…"}` form — which the official `plugin-dev` manifest reference documents in its "complete plugin" example — causes Claude Code to **silently discover zero skills** from that plugin. No error, no warning; the plugin loads and every skill vanishes. Verified against `ph-lib` on 2026-09-19: with the object form, 0 skills; with the string form, all of them. After editing any `plugin.json`, confirm skills still resolve:

```bash
claude -p --plugin-dir plugins/<name> --model haiku --max-turns 1 \
  "Without using any tools: list your available skills starting with '<name>:'." < /dev/null
```

Only model-invocable skills appear in that listing — skills with `disable-model-invocation: true` are correctly absent. Check those with `claude -p --plugin-dir plugins/<name> --max-turns 2 "/<name>:<skill>"`.

**IMPORTANT: Do not set `hooks` in `plugin.json` when the file is at the standard `hooks/hooks.json` path.** That path is loaded automatically, so naming it in the manifest loads it twice and Claude Code rejects the whole hooks file with `Duplicate hooksfile detected`. The key is only for *additional* hook files. `validate-marketplace.py` checks this.

**IMPORTANT: When adding or removing a plugin, you MUST update both the plugin's own `plugin.json` AND `.claude-plugin/marketplace.json` at the root.** Also update the root `README.md` plugin table.

**IMPORTANT: When adding or removing a skill within an existing plugin, bump the plugin's minor version in both `plugin.json` and `.claude-plugin/marketplace.json`, and update the marketplace `description` if the new/removed skill changes the plugin's surface area.** Update the plugin's own `README.md` skills table and structure tree.

**Renaming or removing a skill is a breaking change** — anyone invoking `/old-name` loses it. Bump the plugin's **major** version, not the minor.

Some plugins (`ph-plan`, `ph-build`, `ph-lib`, `ph-lead`, `ph-pm`) pin an explicit `skills` array in `plugin.json`. **When that array is present it must list every skill directory exactly** — a stale or missing path silently drops the skill from the plugin. After adding, removing, or renaming a skill in one of those plugins, verify with:

```bash
# every SKILL.md on disk vs. every path in the skills array — output should be empty
cd plugins/<plugin-name>
diff <(find skills -name SKILL.md | xargs -n1 dirname | sed 's|^|./|' | sort) \
     <(python -c "import json;[print(p) for p in json.load(open('.claude-plugin/plugin.json'))['skills']]" | tr -d '\r' | sort)
```

Docs to update on any skill change, in this order: the category `README.md` → the plugin `README.md` (skills table, structure tree, skill count, version) → the root `README.md` plugin table → `.claude-plugin/marketplace.json`. Skill counts appear in four places — plugin `description` (both files), plugin `README.md` intro, and the root `README.md` table.

## Testing Locally

```bash
claude --plugin-dir plugins/plugin-name
```

## Agent skills

### Issue tracker

Issues live in **Linear**. Each effort is a project milestone; its specs, maps, and research are project Documents linked from the milestone description. The team and project identifiers, and this machine's connection preference, are not committed (this repo is public) — resolve them from `docs/agents/linear-ids.local.md`. Ticket keys may appear in commits, PR bodies, and tracked files. See `docs/agents/issue-tracker.md`.

### Triage labels

The five canonical roles are Linear labels under the workspace-level "Agentic State Machine" group, each label string equal to its role name. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context — one `CONTEXT.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.
