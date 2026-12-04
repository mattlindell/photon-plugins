# Facts: example.org

Each fact has the read-only probe that re-derives it and the value last observed.
`maintain` reruns the probes. A fact marked `unprobed` cannot be re-derived, so
any task that relies on it escalates to `verify` first.

| Fact | Last observed | Probe |
| --- | --- | --- |
| Authoritative nameservers | `ada.ns.cloudflare.com`, `bob.ns.cloudflare.com` | `dig +short NS example.org @1.1.1.1` |
| Apex A record | `192.0.2.10` (current host) | Cloudflare MCP: list records, name `example.org`, type A |
| `www` record | CNAME → `example.org` | Cloudflare MCP: list records, name `www` |
| Apex A record TTL | 3600 | same as Apex A record |
| Proxy (orange cloud) on apex | off | same as Apex A record |
| MX | `example-org.mail.protection.outlook.com` (priority 0) | `dig +short MX example.org` |
| SPF | `v=spf1 include:spf.protection.outlook.com -all` | `dig +short TXT example.org` |
| DMARC | `v=DMARC1; p=quarantine; rua=mailto:dmarc@example.org` | `dig +short TXT _dmarc.example.org` |
| DKIM selectors | `selector1`, `selector2` (CNAME to the tenant) | `dig +short CNAME selector1._domainkey.example.org` |
| TLS issuer and expiry | Let's Encrypt R11, expires 2027-01-28 | `echo \| openssl s_client -connect example.org:443 -servername example.org 2>/dev/null \| openssl x509 -noout -issuer -enddate` |
| Host site ID | `site-4821` | `host-cli sites list --format json` over SSH |
| New host's IP (cutover target) | `198.51.100.24` | `host-cli sites info site-4821 --field ip` |
| Registrar lock | on | **unprobed**: registrar has no API; read in the dashboard |
