#!/usr/bin/env bash
# Step 5 — Send the same SQL injection to both doors and compare status codes.
# 200 = the request reached the shop; 403 = the WAF blocked it.
# Only status codes are printed, so no session token ever reaches the terminal.
set -uo pipefail

code() { curl -s -o /dev/null -w "%{http_code}" "$@"; }

echo "== Product search: ')) --"
echo "Door 1 (3000): $(code "http://localhost:3000/rest/products/search?q=%27%29%29--")"
echo "Door 2 (8080): $(code "http://localhost:8080/rest/products/search?q=%27%29%29--")"

echo "== Login bypass: email ' OR 1=1--"
body='{"email":"'"'"' OR 1=1--","password":"x"}'
echo "Door 1 (3000): $(code -X POST -H 'Content-Type: application/json' -d "$body" http://localhost:3000/rest/user/login)"
echo "Door 2 (8080): $(code -X POST -H 'Content-Type: application/json' -d "$body" http://localhost:8080/rest/user/login)"
