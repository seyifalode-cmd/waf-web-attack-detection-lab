#!/usr/bin/env bash
# Offline repository checks. Needs bash, awk, python3. No Docker and no network used.
# Confirms every shell script parses, the rate-limit config is well formed, the brute-force
# detector flags the attack spikes in the synthetic fixture and stays quiet on the baseline,
# the source PDF matches its recorded hash, and every local Markdown link resolves.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
pass=0; fail=0
ok()  { echo "PASS  $1"; pass=$((pass+1)); }
bad() { echo "FAIL  $1"; fail=$((fail+1)); }
check(){ if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# 1. Every script parses
for s in "$ROOT"/code/*.sh "$ROOT"/validation/*.sh; do
  check "bash syntax: ${s#$ROOT/}" "bash -n '$s'"
done

# 2. Rate-limit config has the pieces the walkthrough describes
CONF="$ROOT/code/nginx/default.conf"
check "rate limit zone defined"        "grep -q 'limit_req_zone' '$CONF'"
check "rate is 10 requests per minute" "grep -q 'rate=10r/m' '$CONF'"
check "login path returns 429"         "grep -q 'limit_req_status 429' '$CONF'"
check "only the login path is limited" "[ \"\$(grep -c 'limit_req ' '$CONF')\" = 1 ]"

# 3. Detector on the synthetic fixture
OUT="$("$ROOT/code/04-detect-brute-force.sh" "$ROOT/validation/fixtures/waf-access.log" 10)"
check "two attack spikes alerted"      "[ \"\$(grep -c '^ALERT' <<<\"\$OUT\")\" = 2 ]"
check "attacker address flagged"       "grep -q 'ALERT.*203.0.113.77' <<<\"\$OUT\""
check "baseline address not flagged"   "! grep -q 'ALERT.*198.51.100.5' <<<\"\$OUT\""
check "50-per-minute spike counted"    "grep -qE 'ALERT.*02:46.*50 failed' <<<\"\$OUT\""

# A gentle run (high threshold) should alert on nothing
QUIET="$("$ROOT/code/04-detect-brute-force.sh" "$ROOT/validation/fixtures/waf-access.log" 1000)"
check "high threshold silences alerts" "! grep -q '^ALERT' <<<\"\$QUIET\""

# 4. Source PDF unchanged
python3 - "$ROOT" <<'PY' && ok "source PDF matches manifest" || bad "source PDF matches manifest"
import hashlib, json, pathlib, sys
root = pathlib.Path(sys.argv[1])
for name, meta in json.loads((root / "evidence/source-manifest.json").read_text()).items():
    data = (root / "docs" / name).read_bytes()
    assert hashlib.sha256(data).hexdigest() == meta["sha256"] and len(data) == meta["bytes"], name
PY

# 5. Local Markdown links resolve
python3 - "$ROOT" <<'PY' && ok "all local Markdown links resolve" || bad "all local Markdown links resolve"
import pathlib, re, sys
root = pathlib.Path(sys.argv[1]); missing = []
for md in root.rglob("*.md"):
    for target in re.findall(r"\]\(([^)#\s]+)", md.read_text()):
        if not re.match(r"[a-z]+:", target) and not (md.parent / target).exists():
            missing.append(f"{md.relative_to(root)} -> {target}")
print(*missing, sep="\n") if missing else None
sys.exit(1 if missing else 0)
PY

echo; echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
