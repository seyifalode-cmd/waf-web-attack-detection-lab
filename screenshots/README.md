# Image provenance

These eight PNGs are extracted directly from the image objects embedded in the original
[walkthrough PDF](../docs/WAF_Lab_Walkthrough.pdf) (`pdfimages -png`). They keep the source
pixels; nothing was re-captured or annotated.

**One change:** in `04-login-bypass-redacted.png`, the admin session token was blacked out in
the original capture. When extracted on its own, a faint line of that token was still legible
below the black box, so the redaction was extended to cover it fully. No other pixels were
altered. The token is for the local OWASP Juice Shop training account only.

| File | PDF page | What it supports |
|---|---:|---|
| [01-docker-working.png](01-docker-working.png) | 3 | Docker confirmed working on the laptop |
| [02-juice-shop.png](02-juice-shop.png) | 3 | The practice shop (OWASP Juice Shop) running locally |
| [03-sqli-two-doors.png](03-sqli-two-doors.png) | 4 | Same SQL injection, two doors: `200` unguarded vs `403` blocked |
| [04-login-bypass-redacted.png](04-login-bypass-redacted.png) | 4 | Login bypass `200` with admin token (redacted) vs `403` blocked |
| [05-false-positive-socketio.png](05-false-positive-socketio.png) | 5 | The WAF blocking the site's own `/socket.io/` traffic (false positive) |
| [06-brute-force-not-blocked.png](06-brute-force-not-blocked.png) | 5 | 50 wrong-password logins, all `401`, none blocked; the per-minute spike |
| [07-rate-limit-rule.png](07-rate-limit-rule.png) | 6 | The nginx rate-limit rule on the login path |
| [08-rate-limit-result.png](08-rate-limit-result.png) | 6 | Through the rate limiter: 6 got through (`401`), 44 blocked (`429`) |

OWASP Juice Shop is open-source and intended for security training. All requests in these
figures were sent to a local copy on `localhost`.
