# Validation

Run from the repository root (needs `bash`, `awk`, `python3`; no Docker, no network):

```bash
validation/check_project.sh
```

What it checks:

1. Every shell script parses (`bash -n`).
2. The [rate-limit config](../code/nginx/default.conf) defines a zone, a 10-requests-per-minute
   rate, a `429` status, and limits only the login path.
3. The [brute-force detector](../code/04-detect-brute-force.sh) flags both attack spikes in the
   synthetic [fixture log](fixtures/waf-access.log), names the attacker address, ignores the
   normal baseline address, and goes quiet when the threshold is set high.
4. The source PDF matches the SHA-256 in [source-manifest.json](../evidence/source-manifest.json).
5. Every relative Markdown link in the repository resolves.

**Scope.** The fixture is synthetic and small. Passing these checks shows the detector and
config behave as documented. It does not re-run the Docker lab or send live attacks. A saved
run is in [local-validation/validation.txt](../evidence/local-validation/validation.txt).
