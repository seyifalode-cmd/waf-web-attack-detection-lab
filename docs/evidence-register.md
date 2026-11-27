# Evidence register and provenance

## Sources

| ID | Artifact | Scope |
|---|---|---|
| S1 | [Walkthrough PDF](WAF_Lab_Walkthrough.pdf), 8 pages | Original write-up, commands, eight terminal/UI figures |
| S2 | [Screenshots](../screenshots/README.md) | Eight figures extracted from S1 |
| V1 | [Local validation run](../evidence/local-validation/validation.txt) | Scripts and detector run against the synthetic fixture |

The PDF is copied unchanged; its SHA-256 is in [source-manifest.json](../evidence/source-manifest.json)
and checked by the validation suite.

## Claim-to-evidence map

| Claim | Source | Limit |
|---|---|---|
| SQL injection blocked by the WAF (`403`) but not the unguarded door (`200`) | S1 p.4 (Fig. 3) | Two status codes from the same request |
| Login bypass returned an admin token on the unguarded door | S1 p.4 (Fig. 4) | Token redacted; local training account only |
| WAF false positive on `/socket.io/` via CRS rule 949110 | S1 p.5 (Fig. 5) | Shows over-blocking, not an attack |
| 50-password brute force all `401`, none blocked by the WAF | S1 p.5 (Fig. 6) | WAF sees single requests, not the rate |
| Rate limiter cut the flood to 6 through, 44 blocked (`429`) | S1 p.6 (Fig. 8) | Illustrative threshold on a local target |

## Reconstruction

The commands were transcribed from S1 into runnable scripts in [../code](../code), with two
additions not in the original PDF: a per-minute **detector** ([04-detect-brute-force.sh](../code/04-detect-brute-force.sh))
and a documented **`/socket.io/` tuning note** ([socketio-tuning.md](../code/modsecurity/socketio-tuning.md),
not applied in the original run). The detector is tested against a synthetic fixture log; the
Splunk/KQL translations in the detection spec are reference only and were not run live.

## Redaction note

In Figure 4 the admin session token was blacked out in the original capture. Extracting the
image on its own left a faint line of the token legible below the box, so the redaction was
extended to cover it fully (see [../screenshots/README.md](../screenshots/README.md)). No result
values were changed.
