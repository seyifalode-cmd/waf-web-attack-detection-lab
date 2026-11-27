#!/usr/bin/env bash
# Remove the lab containers and network. Only touches the names this lab created.
docker rm -f ratelimit waf juiceshop 2>/dev/null || true
docker network rm waflab 2>/dev/null || true
echo "Lab removed."
