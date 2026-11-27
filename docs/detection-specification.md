# Detection specification

## Rule: failed-login spike (brute force / credential stuffing)

| Field | Definition |
|---|---|
| Data source | WAF / reverse-proxy access log (nginx + ModSecurity) |
| Logic | More than **N** `401` responses on `POST /rest/user/login` from one source address within one minute |
| Default threshold | N = 10 per minute (tune to the site's real login volume) |
| Rationale | A WAF blocks bad-looking single requests; brute force is many normal-looking requests. The signal is rate, not content. |
| MITRE ATT&CK | T1110 Brute Force · T1110.003 Password Spraying · T1110.004 Credential Stuffing |
| Severity | Medium, raised to High if any attempt returns `200` (a success inside the flood) |
| Would have fired at | The 02:45 minute (30 failures) and 02:46 (50 failures) in this lab |
| Implementation | [../code/04-detect-brute-force.sh](../code/04-detect-brute-force.sh) |

### Tuning notes

- **Per-account view too.** Also group by target email, not only source IP — credential stuffing
  spreads across many IPs against many accounts, so a per-IP count alone can miss it.
- **A success in the flood changes everything.** If any login in the spike returns `200`, treat it
  as a likely compromise and escalate, don't just rate-limit.
- **Threshold follows real volume.** A busy site's normal login rate may exceed a quiet
  threshold; set N from the baseline, not a fixed guess.

## Signal: WAF false positive (anomaly score)

A `403` from CRS rule **949110** on a path the application uses itself (here `/socket.io/`) is a
false positive, not an attack. Route it to tuning, not to incident response. The fix is a scoped
exclusion for that path — see [../code/modsecurity/socketio-tuning.md](../code/modsecurity/socketio-tuning.md).
Never disable 949110 or the Core Rule Set to clear one false positive.

## Control: rate limit on the login path

Config in [../code/nginx/default.conf](../code/nginx/default.conf): ~10 logins/minute/address,
burst 5, `429` over the limit, applied to `/rest/user/login` only. A short, time-boxed limit is
preferred over a permanent block because an office, café or mobile network can share one address
among many real people.

## From log fields to SIEM

| What you want | This project (awk) | Splunk SPL | Sentinel KQL |
|---|---|---|---|
| Failed logins | `$9 == 401` on the login path | `status=401 uri="/rest/user/login"` | `Status == 401 and Uri == "/rest/user/login"` |
| Per minute | `substr($4,2,17)` as the key | `bin _time span=1m` | `bin(TimeGenerated, 1m)` |
| Count by source | `n[$1]++` | `stats count by src_ip` | `summarize count() by SrcIp` |
| Alert over N | `if (n[k] > t)` | `where count > 10` | `where count_ > 10` |

The Splunk and Sentinel columns are reference translations and were not run against a live
deployment in this lab.
