#!/usr/bin/env bash
# Steps 7 and 9 — Fire N wrong-password logins at one account and count the status codes.
# Usage: code/03-brute-force.sh [PORT] [N]
#   PORT 8080 = through the WAF (all 401, nothing blocked)
#   PORT 8081 = through the rate limiter (mostly 429)
set -uo pipefail
PORT="${1:-8080}"; N="${2:-50}"

for i in $(seq 1 "$N"); do
  curl -s -o /dev/null -w "%{http_code}\n" -X POST -H "Content-Type: application/json" \
    -d "{\"email\":\"admin@juice-sh.op\",\"password\":\"guess$i\"}" \
    "http://localhost:$PORT/rest/user/login"
done | sort | uniq -c
