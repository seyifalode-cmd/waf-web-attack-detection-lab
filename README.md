# WAF & Web Attack Detection Lab — One Shop, Two Doors

**Web Application Firewall · Attack Detection · Log Analysis · Incident Response · $0 Budget**

Oluwaseyi Michael Falode | Cybersecurity & Cloud Security Engineer | Toronto, ON | November 2026

![ModSecurity](https://img.shields.io/badge/ModSecurity-OWASP_CRS-E8562C?style=flat)
![OWASP](https://img.shields.io/badge/OWASP-Juice_Shop-000000?style=flat&logo=owasp&logoColor=white)
![nginx](https://img.shields.io/badge/nginx-rate_limiting-009639?style=flat&logo=nginx&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-containers-2496ED?style=flat&logo=docker&logoColor=white)
![MITRE ATT&CK](https://img.shields.io/badge/MITRE_ATT%26CK-T1110-c9252a?style=flat)
![Cost](https://img.shields.io/badge/Cost-%240-107C41?style=flat)

---

I built one practice website and gave it two doors. **Door 1** (port 3000) leads straight into
the shop, no guard. **Door 2** (port 8080) leads to the same shop, but a guard — a Web
Application Firewall — checks every visitor first. Then I sent the exact same attacks to both
doors. Whatever the guard changes is the whole project.

The WAF **blocked SQL injection** the unguarded door let straight through. But it **missed a
50-request password brute force**, because each guess looked perfectly normal on its own. I
caught that one from the logs and added a rate limiter that stopped it cold. Three layers, three
jobs — and the reason a SOC analyst exists on top of the tooling.

> **Training scope:** the target is [OWASP Juice Shop](https://owasp.org/www-project-juice-shop/),
> an open-source, deliberately vulnerable web app built for security practice. Everything runs in
> Docker on `localhost`; nothing is exposed to the internet, and I only ever attacked my own copy.
> The golden rule: only test systems you own or are authorised to test. Screenshots are extracted
> from my original [walkthrough PDF](docs/WAF_Lab_Walkthrough.pdf).

## Project at a Glance

| | |
|---|---|
| **Target** | OWASP Juice Shop (deliberately vulnerable training app) |
| **Guard** | ModSecurity + OWASP Core Rule Set (`owasp/modsecurity-crs:nginx`) |
| **Tools** | Docker · nginx · curl · macOS Terminal |
| **Attacks** | SQL injection · login bypass · 50-password brute force |
| **WAF blocked** | SQL injection and login bypass → `403` |
| **WAF missed** | Password brute force → all `401`, nothing blocked |
| **Also caught** | A false positive: the WAF blocking the site's own `/socket.io/` traffic |
| **The fix** | nginx rate limit on the login path → 44 of 50 blocked with `429` |
| **Detection** | Per-minute failed-login spike from the access log (MITRE T1110) |
| **Validation** | 18 offline checks on a synthetic log fixture, all passing |
| **Cost** | $0, all on one laptop |

## Contents

- [Why This Matters for a SOC Analyst](#why-this-matters-for-a-soc-analyst)
- [Architecture](#architecture)
- [Key Terms](#key-terms)
- [Phase 1: Build the Lab](#phase-1-build-the-lab)
- [Phase 2: Attack 1 — SQL Injection](#phase-2-attack-1--sql-injection)
- [Phase 3: The WAF Is Not Perfect — False Positives](#phase-3-the-waf-is-not-perfect--false-positives)
- [Phase 4: Attack 2 — Password Brute Force](#phase-4-attack-2--password-brute-force)
- [Phase 5: Detect the Brute Force in the Logs](#phase-5-detect-the-brute-force-in-the-logs)
- [Phase 6: The Fix — A Rate Limit](#phase-6-the-fix--a-rate-limit)
- [The Big Picture: Three Layers, Three Jobs](#the-big-picture-three-layers-three-jobs)
- [The Incident Playbook](#the-incident-playbook)
- [Results and Evidence](#results-and-evidence)
- [How to Reproduce](#how-to-reproduce)
- [Repository Structure](#repository-structure)
- [Lessons Learned and Limitations](#lessons-learned-and-limitations)
- [Skills Demonstrated](#skills-demonstrated)

## Why This Matters for a SOC Analyst

A SOC analyst doesn't usually build websites. But they watch the firewall in front of them:
confirming real attacks, tuning out false alarms, and spotting the attacks that slip past. This
lab builds that exact instinct — what a WAF catches, what it misses, and how you find the rest in
the logs — and it costs nothing.

## Architecture

```text
                 same attack sent to both doors
                 ┌───────────────────────────────┐
                 ▼                               ▼
        Door 1: port 3000              Door 2: port 8080
        (no guard)                     ModSecurity + OWASP CRS
                 │                               │  blocks bad-SHAPED requests
                 ▼                               ▼
         ┌───────────────────────────────────────────┐
         │        OWASP Juice Shop (port 3000)        │
         └───────────────────────────────────────────┘
                 ▲
                 │  login path only
        Door 3: port 8081
        nginx rate limit  →  429 over ~10 logins/min   blocks TOO-MANY requests

   Reading the access log  →  per-minute failed-login spike  →  the analyst's job
```

All three containers run on `localhost` via Docker, on one laptop.

## Key Terms

| Term | Meaning |
|---|---|
| **Port** | A numbered door into a computer. Here 3000 is the unguarded door, 8080 the guarded one. |
| **Status code** | What a site sends back. `200` = OK, `401` = wrong password, `403` = blocked, `429` = too many requests. |
| **SQL injection** | Typing database commands into a box meant for ordinary text, to trick the site's database. |
| **Brute force** | Trying many passwords in a row, fast, hoping one works. |
| **Rate limit** | A rule about how *often* someone may act — e.g. no more than 10 logins in a minute. |
| **WAF** | A filter in front of a site that reads every request and blocks the ones that look like attacks. |
| **Docker / container** | A way to run a ready-made app in a sealed box, without installing it by hand. |

---

## Phase 1: Build the Lab

Three containers, started with Docker, all on one machine: the shop (OWASP Juice Shop), the guard
(ModSecurity + OWASP CRS), and later a rate limiter.

```bash
docker run --rm hello-world         # confirm Docker works
code/01-start-lab.sh                # start the shop (3000) and the WAF (8080)
```

![Docker working on the laptop](screenshots/01-docker-working.png)

*Figure 1: Docker confirmed working. Walkthrough page 3.*

![OWASP Juice Shop running locally](screenshots/02-juice-shop.png)

*Figure 2: The practice shop running locally — the site I attacked. Walkthrough page 3.*

Everything stays on `localhost`. Script: [01-start-lab.sh](code/01-start-lab.sh).

## Phase 2: Attack 1 — SQL Injection

A site stores its data in a database. If it's careless, database *commands* typed into a search
box get mixed into the site's instruction and the database obeys them. I sent the same payload to
both doors:

```bash
code/02-sql-injection.sh
```

![Same SQL injection, two doors: 200 vs 403](screenshots/03-sqli-two-doors.png)

*Figure 3: Same attack, two doors. `200` = it went through the unguarded door; `403` = the WAF
blocked it. Walkthrough page 4.*

Then a nastier version on the login form — email `' OR 1=1--`, which tells the database "let me in
if the password is right OR if 1=1", and 1 always equals 1:

![Login bypass: admin token vs 403](screenshots/04-login-bypass-redacted.png)

*Figure 4: On the unguarded door the login bypass returned `200` and a real admin session token
(blacked out) — logged in as admin with no password. The guarded door returned `403`. Walkthrough
page 4.*

**Result:** same request, one guard, two very different outcomes. The session token is redacted —
showing a token in a public write-up is a bad habit even for a local practice app, and security
awareness matters as much as the result.

## Phase 3: The WAF Is Not Perfect — False Positives

Reading the WAF's own log, it had also blocked something that was **not** an attack: the shop's
normal background traffic (`/socket.io/`, which the site uses to stay connected).

![WAF blocking the site's own traffic](screenshots/05-false-positive-socketio.png)

*Figure 5: The WAF blocking the site's own normal traffic — a false positive (CRS rule 949110).
Walkthrough page 5.*

This is a **false positive**: the guard crying "attack!" at something harmless. In a real job, a
WAF that blocks normal customers is a problem, and tuning it — adding a **narrow exception for
that one path**, without switching the rule off — is exactly the kind of work a SOC analyst does.
The documented fix is in [code/modsecurity/socketio-tuning.md](code/modsecurity/socketio-tuning.md).

## Phase 4: Attack 2 — Password Brute Force

Next, an attack that looks completely different: 50 ordinary login attempts with 50 different
wrong passwords, fired in about a second. No weird characters — just a machine guessing.

```bash
code/03-brute-force.sh 8080 50      # through the WAF
```

![50 brute-force logins, all 401, none blocked](screenshots/06-brute-force-not-blocked.png)

*Figure 6: Every guess came back `401` (wrong password) — none blocked. The same attempts counted
per minute show a clear spike. Walkthrough page 5.*

**The WAF let every guess through** (all `401`, not `403`). Why? Because each single login looks
perfectly normal. The WAF is good at spotting *weird-looking* requests, but blind to
*normal-looking* requests sent too many times.

## Phase 5: Detect the Brute Force in the Logs

Even though the firewall didn't block it, the logs give it away. Counting the login results shows
a wall of failures against one account; counting them per minute shows a sharp spike out of a flat
line. No single request looks bad — the **pattern** is the attack.

```bash
code/04-detect-brute-force.sh       # reads the live WAF log
```

```text
== Failed logins (401) per minute
   1 27/Nov/2026:02:44
  30 27/Nov/2026:02:45
  50 27/Nov/2026:02:46
== Alerts (more than 10 failed logins from one address in one minute)
ALERT  27/Nov/2026:02:45  203.0.113.77  30 failed logins
ALERT  27/Nov/2026:02:46  203.0.113.77  50 failed logins
```

Reading that pattern is the core SOC skill, and it maps to **MITRE ATT&CK T1110 (Brute Force)**.
Full rule in [docs/detection-specification.md](docs/detection-specification.md).

## Phase 6: The Fix — A Rate Limit

To stop brute force you need a different tool: a **rate limit**, a rule about how *often* someone
may act. I added a small nginx container in front of the login page: allow about 10 logins a
minute per visitor, answer `429` ("Too Many Requests") to anyone over the limit — on the login
path only.

```bash
code/05-start-rate-limit.sh         # start the limiter on 8081
code/03-brute-force.sh 8081 50      # same 50-guess flood, through the limiter
```

![Rate-limit rule](screenshots/07-rate-limit-rule.png)

*Figure 7: The rate-limit rule. It applies only to the login path and returns `429` over the
limit. Walkthrough page 6.*

![Rate limiter result: 6 through, 44 blocked](screenshots/08-rate-limit-result.png)

*Figure 8: Three containers running, then the flood result: only 6 guesses got through (`401`),
and 44 were blocked (`429`). Walkthrough page 6.*

**6 allowed, 44 blocked.** A real person logging in once never notices the limit; a machine firing
50 logins burns through its allowance and is stopped cold. Config: [code/nginx/default.conf](code/nginx/default.conf).

---

## The Big Picture: Three Layers, Three Jobs

| Layer | What it checks | Caught in this lab | Result |
|---|---|---|---|
| **WAF** (attack patterns) | WHAT the request contains | SQL injection | `403` |
| **Rate limit** | HOW MANY, how fast | Password brute force | `429` |
| **Detection** (reading logs) | Patterns across many requests | Anything that slips past | the analyst spots it |

The first two layers **block**. The third is a human **watching**. That is exactly why a SOC
exists on top of the tooling — no single layer is enough.

| MITRE ATT&CK | Technique | Seen as |
|---|---|---|
| T1190 | Exploit Public-Facing Application | SQL injection / login bypass |
| T1110 | Brute Force | 50-password login flood |
| T1110.004 | Credential Stuffing | Many guesses against one account |

## The Incident Playbook

After handling an incident, an analyst writes a short playbook so the next person doesn't start
from zero. This lab's playbook for **credential stuffing / brute force on login**:

1. **Confirm it's an attack.** Many failed logins (`401`) from one address or against one account
   in a short window; a spike above the normal flat line. A real traffic surge brings successes
   and orders too — an attack is almost all failures against few accounts.
2. **Investigate.** One address or many? Which account(s)? A high-value one (admin)? Did any
   attempt succeed (`200`)? If yes, treat it as a compromise.
3. **Contain.** Apply or tighten a rate limit on the login path (`429`). Block a single bad
   address; for a shared address prefer a short, time-boxed limit over a permanent block.
4. **Escalate.** If any login succeeded, or a privileged account was hit, escalate to the on-call
   senior and the account owner.
5. **Record.** Note the address(es), account(s), time window, what changed and who was told. Log
   any gap (e.g. "login had no rate limit") so it gets fixed properly.

Full version: [docs/response-playbook.md](docs/response-playbook.md).

## Results and Evidence

| Deliverable | Where | Status |
|---|---|---|
| 8-page original walkthrough | [PDF](docs/WAF_Lab_Walkthrough.pdf) | Original, unchanged (SHA-256 in [manifest](evidence/source-manifest.json)) |
| Eight terminal/UI figures | [screenshots](screenshots/README.md) | Extracted from the PDF, with provenance |
| Lab and attack scripts | [code](code) | Packaged from the walkthrough; detector tested offline |
| Incident report | [case study](docs/case-study.md) | Attacks, results, false positive, the fix |
| Response playbook | [playbook](docs/response-playbook.md) | Confirm / investigate / contain / escalate / record |
| Detection | [spec](docs/detection-specification.md), [detector](code/04-detect-brute-force.sh) | T1110 rule; SPL/KQL translations are reference only |
| Claim-to-evidence map | [evidence register](docs/evidence-register.md) | Every finding traced to a figure |
| Validation run | [validation.txt](evidence/local-validation/validation.txt) | 18/18 checks passed |

## How to Reproduce

### Option A: Run the real lab (Docker)

**Prerequisites:** Docker Desktop.

```bash
git clone https://github.com/seyifalode-cmd/waf-web-attack-detection-lab.git
cd waf-web-attack-detection-lab
code/01-start-lab.sh                 # shop (3000) + WAF (8080)
code/02-sql-injection.sh             # expect 200 then 403
code/03-brute-force.sh 8080 50       # expect all 401 (WAF misses it)
code/04-detect-brute-force.sh        # the per-minute spike + alerts
code/05-start-rate-limit.sh          # limiter on 8081
code/03-brute-force.sh 8081 50       # expect mostly 429
code/stop-lab.sh                     # clean up
```

### Option B: Check the repository offline (no Docker)

```bash
validation/check_project.sh
```

Runs the detector against a **synthetic** log fixture, checks the rate-limit config, verifies the
PDF hash and all Markdown links. See [validation/README.md](validation/README.md) and
[troubleshooting](docs/troubleshooting.md).

## Repository Structure

```text
waf-web-attack-detection-lab/
├── README.md
├── code/
│   ├── 01-start-lab.sh              # shop + ModSecurity WAF
│   ├── 02-sql-injection.sh          # same injection to both doors
│   ├── 03-brute-force.sh            # N wrong-password logins, counted
│   ├── 04-detect-brute-force.sh     # per-minute failed-login spike + alerts
│   ├── 05-start-rate-limit.sh       # nginx rate limiter
│   ├── stop-lab.sh                  # tear down
│   ├── nginx/default.conf           # rate-limit rule (login path only)
│   └── modsecurity/socketio-tuning.md  # the false-positive fix (documented)
├── data/README.md                   # how the lab runs; nothing committed
├── screenshots/                     # eight figures extracted from the PDF
│   └── README.md                    # page-level provenance + redaction note
├── validation/
│   ├── check_project.sh             # 18 offline checks
│   ├── fixtures/waf-access.log      # synthetic log (not evidence)
│   └── README.md
├── evidence/
│   ├── source-manifest.json         # original PDF hash
│   └── local-validation/validation.txt
└── docs/
    ├── WAF_Lab_Walkthrough.pdf
    ├── case-study.md
    ├── detection-specification.md
    ├── evidence-register.md
    ├── response-playbook.md
    └── troubleshooting.md
```

## Lessons Learned and Limitations

- **A WAF blocks attacks by their shape.** It stopped SQL injection the moment it saw the pattern.
- **A WAF is not enough on its own.** It missed the brute force, because each guess looked normal.
- **Different attacks need different controls.** Patterns for injection, rate limits for guessing.
- **Every control makes mistakes.** The WAF blocked the site's own traffic — tuning out false
  positives is real work.
- **The logs are where the analyst lives.** Counting requests revealed the attack the firewall missed.
- **You don't need a budget to learn security.** Real tools, a free practice target, and curiosity
  are enough.

**Limitations:** a small local lab against a training target. It demonstrates mechanisms, not
enterprise-scale tuning. Rate-limit values are illustrative, the `/socket.io/` exclusion is
documented but was not applied in the original run, and the SPL/KQL detection translations are
reference only. The validation fixture is synthetic.

## Skills Demonstrated

**Web application security:** WAF deployment (ModSecurity + OWASP CRS), SQL injection and login
bypass testing, understanding what a WAF catches and misses.

**Detection engineering:** log-based brute-force detection, per-minute spike analysis, rate-based
vs content-based rules, MITRE ATT&CK mapping.

**WAF tuning:** reading ModSecurity anomaly-score logs, diagnosing a false positive, scoping a
narrow exception without weakening the rule set.

**Incident response:** a confirm/investigate/contain/escalate/record playbook for credential
attacks, and a defence-in-depth model.

**Tooling and communication:** Docker, nginx, curl, Bash automation, offline validation, evidence
provenance, and a beginner-friendly write-up.

---

*Practice target: [OWASP Juice Shop](https://owasp.org/www-project-juice-shop/), an open-source
deliberately-vulnerable web app for security training. All attacks were run against a local copy.
Lab, testing and write-up by Oluwaseyi Michael Falode.*

*Oluwaseyi Michael Falode · Cybersecurity & Cloud Security Engineer · Toronto, ON · November 2026*

[GitHub](https://github.com/seyifalode-cmd) · [LinkedIn](https://www.linkedin.com/in/oluwaseyi-falode-bb3b1651/)
