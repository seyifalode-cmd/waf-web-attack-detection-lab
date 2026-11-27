# Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `docker: command not found` | Docker Desktop not installed or not running | Install Docker Desktop and start it, then open a new terminal |
| `port is already allocated` | 3000, 8080 or 8081 in use | Stop the other process, or change the host port in the `-p` flag |
| Shop never answers on 3000 | Juice Shop is still starting | Wait; it can take 30–60s on first run. `docker logs juiceshop` |
| WAF returns 502 | WAF started before the shop, or wrong backend name | Both containers must share the `waflab` network; backend is `http://juiceshop:3000` |
| Every request returns 403 | A browser extension or odd header is tripping the CRS | Test with `curl` first; the lab uses plain curl requests |
| `curl` shows 000 | Nothing is listening on that port | Check `docker ps`; the container may have exited (`docker logs <name>`) |
| Rate limiter never returns 429 | Config not mounted, or requests under the limit | Confirm the volume mount path, and send more than ~10 logins/minute |
| Detector shows no alerts on real logs | Threshold too high, or log format differs | Lower the threshold argument; confirm the access-log field positions match |
| `docker logs waf` is empty | No traffic sent yet | Run an attack script first, then read the log |

## Safety and cleanup

- Everything binds to `127.0.0.1`. Only ever attack your own local copy or a system you are
  authorised to test.
- The session token in screenshots is for the local training account; still redact tokens before
  sharing, and check the redaction covers the whole value.
- Remove the lab with [../code/stop-lab.sh](../code/stop-lab.sh).
