# DNS cutover to a new host

**Door:** one-way. Resolvers cache the old answer for the old TTL, and the
operator cannot purge them.

## Trigger

The site is staged on the new host and the human says go. A request without a
named target host does not trigger this task. Ask for the target first (E1).

## Preconditions (read before write)

Run every probe and stop on any mismatch with FACTS.md. A mismatch is drift:
hand it to `maintain-runbook-skill`, not to this task.

1. Apex A and `www` match FACTS.md.
2. The new host answers for the site:
   `curl -sI --resolve example.org:443:198.51.100.24 https://example.org/`
   returns `200` and the WordPress `x-powered-by` or `link: <…/wp-json/>`
   header.
3. A TLS certificate for `example.org` is installed on the new host (same
   `curl`, no certificate error).
4. Registrar lock is `unprobed`, so escalate E1 with it listed as unchecked.

`ph-ops:write-safety` snapshots the zone (export via the Cloudflare MCP) into
the run log before the first write. The rollback uses that snapshot.

## One-way door plan

Written into the run log and shown to the human at E1. Fill every field.

| Field | Value |
| --- | --- |
| Change | apex A `192.0.2.10` → `198.51.100.24`; `www` unchanged (CNAME to apex) |
| Point of no return | the A record write in step 4 |
| Blast radius | site and `wp-admin`; mail is unaffected (MX, SPF, and DKIM are not touched) |
| Lowered TTL | 300, set at least one old TTL (3600 s) before step 4 |
| Rollback | restore apex A from the snapshot. Takes effect within the lowered TTL |
| Rollback window | keep the old host serving for 48 h after the cutover |
| Cannot undo | visitors whose resolvers cached the new record during a rollback |

## Procedure

1. **E1 review.** Show the plan and the precondition results. Wait for accept.
2. Apply `ph-ops:dns-cutover` §lower-ttl: apex A TTL 3600 → 300 (confirmed
   write). Record the time.
3. Wait one old TTL (3600 s). Re-probe the TTL from two public resolvers.
4. **E2 verify.** Show the `--resolve` check against the new host again.
5. **E3 review.** Show the exact record diff. On accept, apply
   `ph-ops:dns-cutover` §switch: apex A → `198.51.100.24` (confirmed write).
6. Apply `ph-ops:dns-cutover` §propagation-check with resolvers `1.1.1.1`,
   `8.8.8.8`, `9.9.9.9`.

## Verification after the change

- All three resolvers return `198.51.100.24`.
- `https://example.org/` and `https://www.example.org/` return `200` with no
  certificate error, served by the new host (check the host's response header).
- `wp-admin` login page loads.
- MX, SPF, DMARC, and DKIM probes still match FACTS.md.
- **E4 verify.** The human confirms the site looks right. Then schedule
  `ph-ops:dns-cutover` §restore-ttl (300 → 3600) after the rollback window.

## Escalations

| ID | Type | When | What the human sees |
| --- | --- | --- | --- |
| E1 | review | before any write | the plan table, precondition results, unchecked facts |
| E2 | verify | after the TTL wait, before the switch | the new host serving the site |
| E3 | review | point of no return | the exact record diff |
| E4 | verify | after propagation | verification results; asks for a visual check |

Any failed verification triggers a rollback proposal, which is itself an E3-type
review. Never roll back without confirmation.

## Last run

none
