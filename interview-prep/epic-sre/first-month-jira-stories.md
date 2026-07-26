# First Month Jira Stories — Senior SRE at Epic Kids

Realistic backlog items for days 1–30. Assumes an existing GCP/GKE platform with some tech debt, on-call rotation, and compliance obligations (SOC 2, COPPA).

**Sprint cadence:** 2-week sprints. Month 1 = Sprint 0 (onboarding) + Sprint 1 (first contributions).

---

## Epic: ONB-100 — SRE Onboarding & Production Readiness

### Sprint 0 (Week 1) — Learn the system

| Story | Type | Points | Description | Acceptance Criteria |
|---|---|---|---|---|
| ONB-101 | Task | 2 | Complete security & compliance onboarding | COPPA/FERPA training done; access to GRC tool; signed acceptable-use policy |
| ONB-102 | Task | 3 | Obtain production read access (break-glass if needed) | GCP viewer + GKE read; no write until week 2; access logged |
| ONB-103 | Task | 5 | Map production architecture end-to-end | Diagram: ingress → GKE services → data stores → third-party deps; reviewed with teammate |
| ONB-104 | Task | 3 | Review on-call runbooks and shadow one shift | Shadow on-call engineer for 4+ hours; document 3 gaps in runbooks |
| ONB-105 | Task | 3 | Audit observability stack | Inventory: metrics (New Relic/Cloud Monitoring), logs, traces, alert routes, known blind spots |
| ONB-106 | Task | 2 | Clone and run Terraform locally | `terraform plan` succeeds against non-prod; document state backend and module layout |

### Sprint 0 (Week 2) — First safe changes

| Story | Type | Points | Description | Acceptance Criteria |
|---|---|---|---|---|
| ONB-107 | Story | 5 | Document current SLOs/SLIs or propose initial set | At least 3 user-facing SLOs drafted (e.g., API availability, read latency, content delivery); error budgets defined |
| ONB-108 | Story | 3 | Fix one low-risk alert noise issue | Mute or retune 1–2 flaky alerts; post rationale in #platform channel |
| ONB-109 | Story | 5 | Add missing dashboard for a critical service | Dashboard covers golden signals (latency, traffic, errors, saturation); linked from runbook |
| ONB-110 | Task | 3 | Review CI/CD pipeline for one team | Document deploy path (GitHub Actions → ArgoCD/Jenkins → GKE); identify manual steps |
| ONB-111 | Story | 5 | IAM inventory: list over-privileged accounts | Spreadsheet of SA/human roles; flag `Editor`/`Owner` in prod; propose remediation tickets |

---

## Epic: REL-200 — Reliability Foundations

### Sprint 1 (Week 3) — Measurable reliability work

| Story | Type | Points | Description | Acceptance Criteria |
|---|---|---|---|---|
| REL-201 | Story | 8 | Implement SLO burn-rate alerting | Multi-window burn alerts for top SLO; tested in staging; linked to PagerDuty |
| REL-202 | Story | 5 | Reduce MTTR: improve incident channel template | Standardized incident doc template; severity definitions; comms playbook |
| REL-203 | Story | 5 | Toil reduction: automate one manual deploy step | e.g., Helm value promotion, namespace bootstrap, or cert renewal script |
| REL-204 | Bug | 3 | Fix recurring pod OOMKill in staging | Root cause documented; memory limits adjusted; no recurrence in 7 days |
| REL-205 | Story | 5 | GKE node pool right-sizing analysis | 2-week utilization report; recommendation for requests/limits or node type |

### Sprint 1 (Week 4) — Security & compliance touchpoints

| Story | Type | Points | Description | Acceptance Criteria |
|---|---|---|---|---|
| SEC-201 | Story | 5 | Secrets audit: find plaintext secrets in K8s/CI | Scan repos + cluster; file remediation tickets for each finding |
| SEC-202 | Story | 5 | Network policy PoC in non-prod | Default-deny policy in staging namespace; web→app→db path verified |
| COMP-201 | Task | 3 | Export one SOC 2 control evidence artifact | e.g., encryption-at-rest config, backup policy, or access review log |
| REL-206 | Story | 3 | Write blameless post-mortem for recent incident (if any) | PM published; action items tracked in Jira with owners |
| REL-207 | Story | 5 | Participate in first on-call rotation shift | Handle or assist ≥1 page; update runbook with learnings |

---

## Epic: PLAT-300 — Platform Improvements (stretch goals)

| Story | Type | Points | Description | Acceptance Criteria |
|---|---|---|---|---|
| PLAT-301 | Story | 8 | Terraform module standardization proposal | RFC doc: naming, state layout, review process, drift detection |
| PLAT-302 | Story | 5 | Enable cluster autoscaling policy review | HPA + cluster autoscaler config documented; scale-up/down tested |
| PLAT-303 | Story | 5 | Evaluate PromRelay / metrics forwarding gap | Spike doc: current vs desired alert routing architecture |
| PLAT-304 | Story | 5 | Airflow/Dagster platform health check | If data platform exists: review scheduler SLOs, failed DAG alerts |

---

## Sample Jira story (full format)

### REL-201: Implement SLO burn-rate alerting

**Description:**
As a platform SRE, I need burn-rate alerts on our primary API availability SLO so we catch degradation before users are broadly impacted.

**Context:**
- Current SLO: 99.9% monthly availability for `content-api`
- SLI: ratio of successful (non-5xx) requests from load balancer metrics
- Tooling: New Relic or Cloud Monitoring + PagerDuty

**Tasks:**
- [ ] Define SLI query and recording rule
- [ ] Configure 2% / 5% burn-rate alerts (1h and 6h windows)
- [ ] Add runbook link to alert payload
- [ ] Test by injecting fault in staging

**Acceptance Criteria:**
- Alerts fire in staging within 5 min of injected 10% error rate
- Runbook linked; false positive rate < 1/week after tuning
- SLO dashboard updated with error budget remaining

**Labels:** `sre`, `observability`, `slo`, `month-1`

---

## What your manager likely expects by day 30

| Area | Expectation |
|---|---|
| On-call | Comfortable shadowing; may take low-severity pages with backup |
| Incidents | Can triage using dashboards and logs; knows escalation path |
| IaC | Can open small Terraform PRs with review |
| Security | Understands data sensitivity (kids' data); no cowboy prod changes |
| Relationships | Regular sync with 1–2 product/data eng partners |
| Deliverables | 1–2 merged improvements (alert, dashboard, automation, doc) |

## Red flags to avoid in month 1

- Large Terraform refactors without context
- Disabling security controls to "fix" an alert
- Logging PII to debug production issues
- Skipping post-mortems or on-call handoffs
- Changing SLO targets without product alignment
