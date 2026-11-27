# Tuning the `/socket.io/` false positive

**Not applied in the original lab** — this documents the fix a SOC analyst would propose.

## What happened

The shop's own background traffic (`POST /socket.io/...`, used to keep the page connected)
reached an inbound anomaly score of 5 and was blocked with `403` by CRS rule **949110**
("Inbound Anomaly Score Exceeded"). That is a false positive: the WAF turned away the
site's own normal traffic.

Log line from the lab (Figure 5):

```
ModSecurity: Access denied with code 403 (phase 2).
Matched "Operator `Ge' ... against variable `TX:BLOCKING_INBOUND_ANOMALY_SCORE'
[uri "/socket.io/"] [id "949110"] [msg "Inbound Anomaly Score Exceeded (Total Score: 5)"]
```

## The principle

Make a **narrow exception for that one path**. Do not switch off rule 949110, and do not
disable the Core Rule Set. Blanket-disabling a rule to clear one false positive is how real
attacks get through later.

## Steps

1. Find which contributing rule(s) added to the score on that path (949110 only reports the total):

   ```bash
   docker logs waf 2>&1 | grep 'socket.io' | grep -oE 'id "[0-9]+"' | sort | uniq -c
   ```

2. Add a scoped exclusion for `/socket.io/` that removes only those contributing rule IDs,
   placed in `REQUEST-900-EXCLUSION-RULES-BEFORE-CRS.conf`, using ModSecurity's
   `ctl:ruleRemoveById` or `SecRuleUpdateTargetById` targeted at the `/socket.io/` URI.

3. Re-run normal browsing and confirm `/socket.io/` now returns `200` while the SQL
   injection from Step 5 is still blocked with `403`. An exception that also lets the attack
   through is not a fix.

See the [OWASP CRS false-positive tuning guide](https://coreruleset.org/docs/concepts/false_positives_tuning/)
for the exact exclusion syntax and the current recommended approach.
