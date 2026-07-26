# Project Round Interview Q&A — Senior SRE (Epic Kids)

Behavioral and project-deep-dive questions with **STAR** answers (Situation, Task, Action, Result). Customize the bracketed placeholders with your real experience.

---

## Leadership & collaboration

### Q1: Tell me about a time you improved production reliability measurably.

**Answer (STAR):**

**Situation:** At [Company], our API had 3–4 P1 incidents per quarter. MTTR averaged 90 minutes. No formal SLOs existed.

**Task:** I was asked to reduce incident frequency and improve our ability to detect issues before users reported them.

**Action:**
- Defined 3 SLOs with product (availability, latency, error rate) using load balancer + APM data
- Implemented burn-rate alerting in [New Relic/Cloud Monitoring] with PagerDuty integration
- Led blameless post-mortems; tracked recurring themes (connection pool exhaustion, deploy-related regressions)
- Automated connection pool tuning and added pre-deploy smoke tests in CI
- Created a service catalog linking each service to its dashboard and runbook

**Result:**
- P1 incidents dropped from 4/quarter to 1/quarter over 6 months
- MTTR reduced from 90 min to 35 min (faster detection + better runbooks)
- 99.95% SLO achieved for 3 consecutive months

**Epic angle:** "For a kids' reading platform, I'd apply the same pattern starting with the content-delivery and auth paths — the user journeys that matter most to children and teachers."

---

### Q2: Describe a conflict with a product team about stability vs. shipping features.

**Answer (STAR):**

**Situation:** Product wanted to launch a major feature during back-to-school season. Our error budget for the recommendation API was at 15% remaining with 3 weeks left in the month.

**Task:** Balance business need (peak acquisition period) with reliability obligations.

**Action:**
- Presented error budget data in a shared dashboard — not opinions
- Proposed a phased rollout: 5% → 25% → 100% with automated rollback on error-rate spike
- Negotiated a 1-week feature freeze on unrelated services to protect budget
- Paired an app engineer with me for on-call coverage during rollout

**Result:**
- Feature launched on schedule with canary deploy
- Error budget ended month at 8% remaining — tight but acceptable
- Product team adopted phased rollouts as standard practice

---

### Q3: How do you partner with data engineering on platform issues?

**Answer:**

Data teams have different failure modes than stateless APIs — batch backlogs, partition skew, long-running jobs.

**My approach:**
1. **Shared SLOs** — DAG success rate, data freshness (e.g., "recommendations updated within 4 hours")
2. **Platform boundaries** — I own Airflow/Dagster uptime; they own DAG logic
3. **Office hours** — weekly 30-min platform clinic for infra questions
4. **Self-service templates** — Helm charts / Terraform modules for standard data job deployment
5. **Joint incidents** — when a data pipeline failure affects the app (stale recommendations), both teams in the war room

**Example:** Airflow scheduler OOM during peak DAG run. I increased scheduler memory, added pod anti-affinity, and helped data team split a monolithic DAG into smaller tasks. Freshness SLO recovered within a week.

---

## Security & compliance projects

### Q4: Tell me about a security improvement you led on cloud infrastructure.

**Answer (STAR):**

**Situation:** Security audit found 40+ GCP service account keys checked into repos and shared via Slack. SOC 2 finding pending.

**Task:** Eliminate key-based auth and implement Workload Identity across GKE workloads before next audit.

**Action:**
- Inventoried all SA keys and their consumers
- Created per-service GCP SAs with least-privilege IAM
- Configured Workload Identity bindings for each K8s namespace
- Rotated and revoked all JSON keys
- Added Checkov policy in CI to block `google_service_account_key` resources
- Documented break-glass key procedure (time-limited, audited)

**Result:**
- Zero standing SA keys in production within 8 weeks
- SOC 2 finding closed with automated evidence export
- No production incidents during migration (parallel-run period)

---

### Q5: How would you handle discovering that application logs contain children's PII?

**Answer (STAR):**

**Situation:** During a log audit at [Company], we found user emails and reading progress in application info-level logs shipped to our central logging platform.

**Task:** Remediate the leak, prevent recurrence, and provide evidence for compliance review.

**Action:**
- Immediately scoped blast radius — which services, retention period, who had log access
- Worked with legal/compliance on notification requirements
- Deployed log scrubbing at ingestion (regex + structured field redaction)
- Fixed app code to stop logging PII (replaced with hashed user IDs)
- Added CI lint rule blocking known PII field names in log statements
- Restricted log bucket IAM to break-glass + security roles

**Result:**
- PII removed from hot storage within 72 hours; cold storage purged per retention policy
- No recurrence in 12 months; added to onboarding checklist for new services
- Compliance team accepted remediation plan

**Epic relevance:** COPPA makes this a high-severity finding — speed and thoroughness matter.

---

## Incident management

### Q6: Tell me about your hardest production incident.

**Answer (STAR):**

**Situation:** Black Friday traffic spike caused cascading failures — API gateway timeouts → retry storms → DB connection exhaustion → full outage. 45 minutes before detection (users reported via social media before alerts fired).

**Task:** Restore service and prevent recurrence.

**Action:**
- Declared P1; froze deploys
- Identified retry storm via trace analysis — clients retrying 5x on timeout
- Emergency mitigations: increased connection pool, enabled aggressive caching, deployed rate limiting at gateway
- Long-term: circuit breakers in clients, exponential backoff, bulkhead connection pools per service, load test at 3x peak

**Result:**
- Service restored in 2 hours
- Post-mortem produced 8 action items; 7 completed within 30 days
- Next peak event handled with zero P1 — alerts fired at 2% error rate within 3 minutes

---

### Q7: How do you run a blameless post-mortem?

**Answer:**

**Structure:**
1. **Timeline** — minute-by-minute from detection to resolution
2. **Impact** — users affected, duration, data impact
3. **Root cause** — 5-whys to systemic cause (not "human error")
4. **What went well** — fast rollback, good comms
5. **What went poorly** — detection gap, missing runbook
6. **Action items** — each with owner, due date, priority; tracked in Jira

**Rules:**
- No naming/blaming individuals
- Focus on systems and processes
- Publish internally within 48 hours
- Review action item completion in 30 days

**Metric:** Track "% of action items completed on time" — target > 90%.

---

## Infrastructure & automation projects

### Q8: Describe a Terraform/IaC project you're proud of.

**Answer (STAR):**

**Situation:** Infrastructure was split across click-ops console changes and 3 inconsistent Terraform repos. Drift was common; new environments took 2 weeks to provision.

**Task:** Consolidate IaC, enable self-service environment provisioning for engineering teams.

**Action:**
- Designed module library: `vpc`, `gke-cluster`, `cloudsql`, `iam-binding`
- Standardized state layout: `gs://tf-state/{env}/{component}/terraform.tfstate`
- Built GitHub Actions pipeline: plan on PR, apply on merge to `main` (staging), manual approval for prod
- Created `env/prod/terraform.tfvars` pattern for environment-specific values
- Wrote RFC and ran 2 lunch-and-learns for engineers

**Result:**
- New staging environment: 2 weeks → 4 hours
- Drift incidents: ~2/month → near zero
- 6 teams adopted modules within one quarter

---

### Q9: Tell me about reducing CI/CD pipeline time or improving deploy safety.

**Answer (STAR):**

**Situation:** Deploy pipeline took 45 minutes (sequential integration tests, manual approval bottleneck). Teams deployed once a week; hotfixes were painful.

**Task:** Cut pipeline time and add automated safety gates.

**Action:**
- Parallelized test suites in GitHub Actions (unit / integration / contract)
- Introduced Docker layer caching and smaller base images
- Added automated smoke tests post-deploy to staging
- Implemented ArgoCD sync with health checks before promoting to prod
- Kept manual approval for prod but automated everything else

**Result:**
- Pipeline: 45 min → 12 min
- Deploy frequency: weekly → daily
- Rollback time: 20 min (manual) → 3 min (`git revert` + ArgoCD sync)
- Zero failed prod deploys in Q2 due to smoke test catches

---

## On-call & culture

### Q10: How do you approach on-call sustainably?

**Answer:**

**During shift:**
- Triage before deep-diving — severity, blast radius, escalate early
- Use runbooks; update them when they're wrong
- Hand off clearly — open incidents, context, next steps

**Sustainability practices:**
- Alert tuning is everyone's job — weekly review
- Limit pages to < 2 actionable per shift
- Compensated on-call or time-off-in-lieu per company policy
- Secondary on-call for backup on P1s
- "No deploy Friday" optional policy during high-risk periods

**Quote:** "Burned-out on-call engineers make mistakes that cause more pages. Sustainable on-call is a reliability investment."

---

### Q11: Why Epic Kids? Why this role?

**Answer framework:**

1. **Mission alignment** — education technology with real impact on children's literacy
2. **Technical fit** — GCP/GKE/Terraform/observability match my experience
3. **Scope** — senior role owning reliability + security + compliance is the work I want
4. **Challenge** — COPPA/FERPA + consumer scale + data platform is a compelling problem space
5. **Growth** — opportunity to shape SLO culture and platform practices

**Avoid:** Generic "I love kids" without technical substance. Pair mission with specific skills.

---

## Questions to ask the interviewer

### Engineering / SRE lead
1. What are your current SLOs, and how mature is error-budget-driven release policy?
2. What's the split between proactive platform work and reactive firefighting?
3. How is on-call structured — rotation size, page volume, escalation?
4. What's the biggest reliability risk on the roadmap right now?

### Security / compliance
5. Where are you in the SOC 2 cycle? Any open infrastructure findings?
6. How is child data segmented in GCP today — VPC SC, separate projects?
7. Who owns COPPA compliance — legal, security, or shared with engineering?

### Platform / architecture
8. What's the current state of GitOps — ArgoCD adoption %?
9. How do product and data engineering teams interact with the platform team?
10. What does success look like for this role in the first 90 days?

---

## Quick reference: Map your stories to JD bullets

| JD responsibility | Story to prepare |
|---|---|
| SLOs/SLIs, reduce toil | Q1, Q2 |
| Cloud infra, GKE, autoscaling | Q8, Q9, technical Q8 |
| CI/CD pipelines | Q9, technical Q12 |
| Observability stack | Q1, Q6, technical Q10–11 |
| Terraform / IaC | Q8, technical Q6, Q13 |
| Platform security | Q4, Q5, technical Q5, Q14 |
| Compliance / audit | Q5, technical Q14–15 |
| On-call / incidents | Q6, Q7, Q10, technical Q2 |
| Partner with eng teams | Q3, Q2 |
