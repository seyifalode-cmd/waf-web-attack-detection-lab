#!/usr/bin/env bash
# Step 8 — Start the nginx rate limiter (port 8081) in front of the same shop.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
docker run -d --name ratelimit --network waflab -p 127.0.0.1:8081:8081 \
  -v "$DIR/nginx/default.conf:/etc/nginx/conf.d/default.conf:ro" nginx:latest
sleep 2
curl -s -o /dev/null -w "Rate limiter is up, single login returns: %{http_code}\n" \
  -X POST -H "Content-Type: application/json" \
  -d '{"email":"admin@juice-sh.op","password":"guess1"}' http://localhost:8081/rest/user/login
