# Data

**No application or attack traffic is committed here.** The target is run on demand with
[code/01-start-lab.sh](../code/01-start-lab.sh), and attacks are generated locally.

| Property | Value in this lab |
|---|---|
| Target | OWASP Juice Shop (`bkimminich/juice-shop`), a deliberately vulnerable training app |
| WAF | ModSecurity + OWASP Core Rule Set (`owasp/modsecurity-crs:nginx`) |
| Doors | Port 3000 = no guard; port 8080 = behind the WAF; port 8081 = behind the rate limiter |
| Binding | `127.0.0.1` only — nothing is exposed to the network |

The file in [validation/fixtures](../validation/fixtures) is a **synthetic** nginx/ModSecurity
access log. It uses documentation-only addresses (`203.0.113.77`, `198.51.100.5`) and reproduces
the shape of the lab's brute-force spike (a flat baseline, then 30 and 50 failed logins in two
consecutive minutes). It exists only so the detector can be tested offline. It is not real
traffic and not evidence.
