# TLS expiry check

**Door:** none. Read-only.

## Trigger

- Weekly schedule.
- Any DNS cutover finishes.

## Procedure

1. Apply `ph-ops:tls` §expiry-probe to `example.org` and `www.example.org`.
2. Compare the issuer with FACTS.md. A changed issuer is drift: report it.
3. Write the result to the run log.

## Verification after the change

Not applicable. Nothing changes.

## Escalations

| ID | Type | When | What the human sees |
| --- | --- | --- | --- |
| E1 | review | expiry is under 14 days, or the issuer changed | the probe output and the host's renewal setting |

When E1 does not fire, the run ends silently with a log entry. That is why this
task is the candidate for running unattended (PV-212).

## Last run

none
