#!/usr/bin/env bash
# Step 7 — Find brute force in the WAF's access log, even though the WAF let it through.
# Usage: code/04-detect-brute-force.sh [LOGFILE] [THRESHOLD_PER_MINUTE]
#   LOGFILE   defaults to the live log from the "waf" container (docker logs waf)
#   THRESHOLD defaults to 10 failed logins (401) per minute
set -euo pipefail
THRESHOLD="${2:-10}"

LOGFILE="${1:-}"
if [ -n "$LOGFILE" ]; then
  LOG() { cat "$LOGFILE"; }
else
  LOG() { docker logs waf 2>&1; }
fi

logins() { LOG | grep 'POST /rest/user/login HTTP' | grep -E '" [0-9]{3} ' || true; }

echo "== Login results by status code"
logins | awk '{print $9}' | sort | uniq -c

echo "== Failed logins (401) per minute"
logins | awk '$9 == 401 {print substr($4, 2, 17)}' | sort | uniq -c

echo "== Alerts (more than $THRESHOLD failed logins from one address in one minute)"
logins | awk -v t="$THRESHOLD" '$9 == 401 {k = $1 " " substr($4, 2, 17); n[k]++}
  END {for (k in n) if (n[k] > t) {split(k, a, " "); printf "ALERT  %s  %s  %d failed logins\n", a[2], a[1], n[k]; found=1}
       if (!found) print "none"}' | sort
