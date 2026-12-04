# Add or change a mail-auth record

**Door:** two-way for SPF includes and DKIM selectors. A DMARC policy step up to
`p=reject` is one-way, because receivers drop mail and cannot be recalled. That
step needs its own plan (see `ph-ops:mail-authentication` §dmarc-staging).

## Trigger

- A new service will send mail as `example.org` (a form plugin, a CRM).
- A DMARC aggregate report shows a legitimate sender failing.

## Preconditions (read before write)

1. SPF, DMARC, and DKIM match FACTS.md.
2. Count SPF DNS lookups after the change (`ph-ops:mail-authentication`
   §spf-lookup-count). Stop at 10.

## Procedure

1. **E1 input.** Ask for the sending service and its documented SPF include or
   DKIM CNAME targets. Never guess them.
2. Draft the new record with `ph-ops:mail-authentication` §spf-merge or
   §dkim-cname.
3. **E2 review.** Show the old and new record values and the lookup count.
4. Write the record through the Cloudflare MCP (confirmed write).

## Verification after the change

- The record resolves from two public resolvers.
- SPF lookup count is 10 or fewer.
- **E3 verify.** The human sends a test message from the new service. The agent
  reads the `Authentication-Results` header the human pastes back and confirms
  `spf=pass` or `dkim=pass`.

## Escalations

| ID | Type | When | What the human sees |
| --- | --- | --- | --- |
| E1 | input | start | a request for the service's published values |
| E2 | review | before the write | the record diff and lookup count |
| E3 | verify | after the write | a request for a test message's headers |

## Last run

none
