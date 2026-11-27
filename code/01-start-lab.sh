#!/usr/bin/env bash
# Step 4 — Start the practice shop (door 1, port 3000) and the ModSecurity WAF in front of it (door 2, port 8080).
# Everything binds to localhost on your own machine. Requires Docker Desktop.
set -euo pipefail

docker run --rm hello-world >/dev/null && echo "Docker is working."

docker network inspect waflab >/dev/null 2>&1 || docker network create waflab

# Door 1: OWASP Juice Shop, a deliberately vulnerable shop built for security training.
docker run -d --name juiceshop --network waflab -p 127.0.0.1:3000:3000 bkimminich/juice-shop

# Door 2: ModSecurity + OWASP Core Rule Set (CRS), proxying to the same shop.
docker run -d --name waf --network waflab -p 127.0.0.1:8080:8080 \
  -e BACKEND=http://juiceshop:3000 \
  owasp/modsecurity-crs:nginx

echo "Waiting for the shop to start..."
until curl -s -o /dev/null http://localhost:3000; do sleep 2; done
echo "Door 1 (no guard): http://localhost:3000"
echo "Door 2 (WAF):      http://localhost:8080"
