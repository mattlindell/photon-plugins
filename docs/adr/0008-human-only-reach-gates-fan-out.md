# Human-only Reach gates fan-out

A skill is human-only when it fans out across several agents or models, because
each invocation of it is expensive, and an agent that reaches for it unprompted
spends that cost without anyone deciding to. When a skill stops fanning out and
runs in the main thread or in a single subagent, it loses the gate and becomes
agent-reachable, with a description carrying its triggers. The pstack-claude
port in PV-187 applied this to `architect` and `reflect`. `interrogate` keeps
its three-family panel, so it stays human-only, as do `arena` and `swarm`.

## Consequences

- An agent-reachable skill cannot hand off to a human-only one. When it reaches
  the point where the expensive skill would run, it stops and names it as a
  Pointer (`/arena`), and in an unattended run that becomes a decision ticket.
  `lint-handoffs.py` enforces this.
- dispatch's list of expensive machinery names only skills that fan out.
- Fan-out is a sufficient reason for human-only Reach, not the only one.
  `correct` and `thermo-nuclear-review` run inline and stay human-only for
  their own reasons. This decision does not reopen them.
