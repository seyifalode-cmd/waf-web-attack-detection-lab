# Response playbook: credential stuffing / brute force on login

Written from this lab (walkthrough section 10). Actions are recommendations; the lab itself only
detected and rate-limited.

## 1. Confirm it's an attack

- [ ] Many failed logins (`401`) from one address, or against one account, in a short window.
- [ ] A spike above the normal flat baseline (count per minute, not just total).
- [ ] A real traffic surge brings successes and orders too; an attack is almost all failures
      against few accounts. If it's nearly all failures, it's an attack.

## 2. Investigate

- [ ] One address or many? Which account(s)? Is a high-value one (admin) targeted?
- [ ] **Did any attempt succeed (`200`)?** If yes, treat it as a compromise — go to Escalate.
- [ ] Pull the full request list for the source/account (`code/04-detect-brute-force.sh`).

## 3. Contain

| Action | Why |
|---|---|
| Apply or tighten a rate limit on the login path (`429`) | Stops the machine-gun guessing without content rules |
| Block a single clearly-bad address | Fast relief for one attacker |
| For a shared address, prefer a short, time-boxed limit over a permanent block | An office or mobile network shares one IP among real users |
| Do **not** disable the WAF or its rules to stop this | Brute force needs a rate control, not a weaker WAF |

## 4. Escalate

- [ ] If any login succeeded, or a privileged account was hit, escalate to the on-call senior and
      the account owner. Force a password reset and review the account's recent activity.

## 5. Record

- [ ] Note the address(es), account(s), time window, what was changed and who was told.
- [ ] Log any gap (e.g. "the login path had no rate limit") so it gets fixed properly.
- [ ] If a false positive surfaced during triage (e.g. `/socket.io/` blocked by 949110), file it
      as a tuning task, separate from the incident.
