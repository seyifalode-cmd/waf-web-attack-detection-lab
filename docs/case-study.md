# Case study: one shop, two doors

**Environment:** local Docker lab on a laptop · **Target:** OWASP Juice Shop (training app) ·
**Analyst:** Oluwaseyi Michael Falode · **Cost:** $0

## Summary

I put one practice website behind two doors — one unprotected (port 3000), one behind a
ModSecurity WAF (port 8080) — and sent identical attacks to both. The WAF **blocked SQL
injection** (403) that the unguarded door let through (200), but **missed a 50-request password
brute force** (every attempt answered 401, none blocked). I then detected the brute force from
the logs and added an nginx rate limiter that cut it from 50 successful attempts to 6.

## The three attacks and results

| Attack | Unguarded door (3000) | WAF door (8080) | Rate limiter (8081) |
|---|---|---|---|
| SQL injection in product search (`')) --`) | `200` reached DB | **`403` blocked** | n/a |
| Login bypass (`' OR 1=1--`) | `200` + admin token | **`403` blocked** | n/a |
| 50-password brute force on one account | all `401` | all `401` (**not blocked**) | **44× `429`**, 6× `401` |

## Why the WAF blocked injection but missed brute force

A WAF matches the **shape of a single request**. The SQL injection contains characters and
patterns the OWASP Core Rule Set recognises, so it was blocked the moment it arrived. Each
brute-force login, on its own, looks perfectly normal — a well-formed POST with an email and a
password. Nothing in any single request is suspicious. The attack lives in the **pattern across
many requests**: dozens of failures against one account in seconds. The WAF has no view of that
pattern, so it let every attempt through.

## The false positive

Reading the WAF's own log, rule **949110** ("Inbound Anomaly Score Exceeded") had blocked the
shop's own `POST /socket.io/` background traffic with 403. That is a false positive: the guard
turning away the site's normal visitors. The fix is a narrow exception for that one path, not
switching the rule off. See [detection-specification.md](detection-specification.md) and
[../code/modsecurity/socketio-tuning.md](../code/modsecurity/socketio-tuning.md).

## The detection and the fix

- **Detection.** Counting login results showed a wall of 401s against one account; counting them
  per minute showed a spike (30, then 50) out of a flat baseline. No single request looks bad —
  the pattern is the attack. This is the SOC analyst's half of the job.
- **Fix.** A rate limit (about 10 logins/minute/address, `429` over the limit) on the login path
  only. A real person logging in once never notices it; a machine firing 50 logins is stopped
  cold.

## The model to carry into the job

| Layer | What it checks | Caught here | Result |
|---|---|---|---|
| WAF (attack patterns) | WHAT the request contains | SQL injection | `403` |
| Rate limit | HOW MANY, how fast | Password brute force | `429` |
| Detection (reading logs) | Patterns across many requests | Anything that slips past | the analyst spots it |

The first two layers block. The third is a human watching. No single layer is enough — which is
exactly why a SOC exists on top of the tooling.

## Limitations

This is a small local lab against a training target. It demonstrates mechanisms, not
enterprise-scale tuning. The rate-limit values are illustrative; the `/socket.io/` exclusion is
described but was not applied in the original run. See the [evidence register](evidence-register.md).
