# Technical Interview Q&A — Senior SRE (Epic Kids)

Deep technical questions with model answers. Tailored to GCP, GKE, Terraform, observability, security, and compliance for a children's reading platform.

---

## SRE fundamentals

### Q1: How do you define and operationalize SLOs for a consumer app like Epic?

**Answer:**
I start from user journeys, not infrastructure metrics. For a reading app, examples:

| SLI | SLO target | Why it matters |
|---|---|---|
| Content API availability | 99.9% / 30d | Kids can't load books |
| Page load p95 latency | < 2s | Engagement drops on slow loads |
| Recommendation feed success rate | 99.5% | Personalization drives retention |

**Operationalization:**
1. Define SLI as a ratio of good events / total events from load balancer or APM traces.
2. Set error budget = `1 - SLO` (99.9% → 43.2 min downtime/month).
3. Alert on **burn rate**, not static thresholds — e.g., 2% budget consumed in 1 hour = page.
4. Tie release policy to budget: if budget is exhausted, freeze feature deploys; allow only reliability fixes.

For COPPA contexts, I'd also track **auth/session reliability** separately since login failures affecting children have higher severity.

---

### Q2: Walk through how you'd respond to a P1: "Kids can't load books in production."

**Answer:**
1. **Acknowledge** in incident channel; assign Incident Commander if large.
2. **Assess blast radius** — all users vs region vs one service? Check synthetic monitors, status page, support tickets.
3. **Triage layers:**
   - Edge: Cloud CDN / LB health, SSL cert expiry, WAF blocks
   - App: GKE pod status, recent deploys, HPA maxed, OOMKills
   - Data: Cloud SQL connections, replication lag, connection pool exhaustion
   - Dependencies: content storage (GCS), auth provider, third-party APIs
4. **Mitigate fast** — rollback last deploy, scale pods, fail over read replica, enable cached content mode if available.
5. **Communicate** — internal updates every 15 min; external status if customer-facing.
6. **Post-incident** — blameless post-mortem within 48h; action items for detection gap (why didn't we alert earlier?).

**Key phrase for Epic:** Prioritize restoring read access over root-cause analysis during the incident.

---

### Q3: How do you reduce toil? Give an example.

**Answer:**
Toil = manual, repetitive, tactical work that doesn't persist value.

**Example:** Engineers manually restart stuck Airflow DAG workers weekly.

**Fix:**
1. Measure: 2 hours/week × 4 engineers = 8 eng-hours/month.
2. Automate: liveness probe + auto-restart policy, or cron job that recycles unhealthy workers.
3. Prevent: fix upstream memory leak; add alert on restart count.
4. Verify: toil ticket closed; no manual restarts for 30 days.

I track toil reduction in quarterly goals and protect time for automation after every recurring manual task.

---

## GCP & networking

### Q4: Design a secure GCP network for Epic's GKE workloads handling children's data.

**Answer:**

```
Corporate/VPN ──► Internal LB ──► GKE (web) ──► GKE (app) ──► Cloud SQL (private)
                                      │                │
                                      ▼                ▼
                                 Artifact Registry   Secret Manager
                                 (Private Google Access)
```

**Controls:**
- **VPC** with subnets per tier; no public IPs on nodes
- **Private GKE cluster** — private endpoint, master authorized networks
- **Cloud SQL** — private IP only, VPC peering, automated backups, CMEK optional
- **Firewall / NetworkPolicies** — default deny; explicit allow web→app→db
- **Cloud NAT** — controlled egress only; no inbound from internet for internal services
- **VPC Service Controls** — perimeter around GCS buckets with child data
- **IAM** — Workload Identity; no SA key files

**Compliance note:** Ensure logs and traces don't capture child PII; use sampling and redaction.

---

### Q5: Explain Workload Identity and why it matters.

**Answer:**
Workload Identity lets a Kubernetes service account impersonate a GCP service account without downloading JSON keys.

**Flow:**
1. K8s SA annotated with GCP SA email
2. IAM binding: `roles/iam.workloadIdentityUser` for the K8s SA principal
3. Pod requests GCP tokens via metadata server; GCP IAM evaluates permissions

**Why it matters:**
- Eliminates long-lived keys (common breach vector)
- Per-workload least privilege (app SA can't access data pipeline buckets)
- Auditable via Cloud Audit Logs

**Interview tip:** Mention you'd never mount `GOOGLE_APPLICATION_CREDENTIALS` JSON in prod pods.

---

### Q6: How do you handle Terraform state and change safety at scale?

**Answer:**
- **Remote state** in GCS with versioning + locking (native or Terraform Cloud)
- **State per environment** or per domain (network, gke, data) — avoid one giant state
- **Modules** for repeatable patterns (GKE cluster, Cloud SQL, IAM bindings)
- **PR-based workflow** — `terraform plan` in CI, mandatory review, `apply` only from pipeline
- **Drift detection** — scheduled plan; alert on unexpected diffs
- **Policy as code** — OPA/Sentinel/Checkov to block public buckets, open firewall rules
- **Import strategy** — document for brownfield resources

For Epic, I'd also require compliance tags on all resources (`environment`, `data-classification`, `owner`).

---

## Kubernetes / GKE

### Q7: A deployment is slow-rolling and pods are CrashLoopBackOff. Debug steps?

**Answer:**
```bash
kubectl describe pod <pod> -n <ns>          # Events: OOMKilled, probe failures, image pull errors
kubectl logs <pod> -n <ns> --previous       # Logs from crashed container
kubectl get events -n <ns> --sort-by='.lastTimestamp'
```

**Common causes:**
| Symptom | Likely cause |
|---|---|
| `ImagePullBackOff` | Wrong tag, registry auth, deleted image |
| `OOMKilled` | Memory limit too low; memory leak |
| `CrashLoopBackOff` + probe failures | App not ready on probe path/port |
| `CreateContainerConfigError` | Missing secret/configmap |
| Works locally, fails in prod | Wrong env vars; missing Workload Identity binding |

**Fix pattern:** Reproduce in staging → fix → roll forward (don't leave broken rollout).

---

### Q8: How do you design autoscaling for a spiky consumer app (e.g., school hours)?

**Answer:**
**Two layers:**

1. **HPA (pod level)** — scale on CPU, memory, or custom metrics (requests/sec from Prometheus/New Relic)
   ```yaml
   metrics:
   - type: Resource
     resource: { name: cpu, target: { type: Utilization, averageUtilization: 70 }}
   - type: Pods
     pods: { metric: { name: http_requests_per_second }, target: { type: AverageValue, averageValue: "100" }}
   ```

2. **Cluster Autoscaler (node level)** — add nodes when pods are unschedulable; remove when utilization drops

**For school-hour spikes:**
- Pre-scale before known peaks (cron-based KEDA scaler or scheduled HPA override)
- Set `minReplicas` high enough to handle baseline without cold start
- Use **PodDisruptionBudgets** so node drains don't take down all replicas
- Load test with realistic traffic shape (not flat line)

**Cost guardrail:** max node pool size + budget alerts on GCE spend.

---

### Q9: How do Helm and ArgoCD fit together?

**Answer:**
- **Helm** — packages K8s manifests as charts; templating + release versioning
- **ArgoCD** — GitOps controller; watches Git repo, syncs cluster state to desired state

**Flow:**
```
Dev merges PR → Git (helm values + chart version) → ArgoCD detects drift → sync to GKE
```

**Benefits:**
- Auditable deploy history (Git commits)
- Easy rollback (`git revert` + sync)
- Drift detection (manual kubectl changes flagged)

**SRE responsibilities:** maintain chart standards, enforce sync policies (auto vs manual for prod), integrate health checks and smoke tests post-sync.

---

## Observability

### Q10: Design an observability strategy for Epic's platform.

**Answer:**
**Three pillars + one rule:**

| Pillar | Tool (per JD) | Epic-specific focus |
|---|---|---|
| Metrics | New Relic / Cloud Monitoring | Golden signals per service; SLO dashboards |
| Logs | Cloud Logging / NR logs | **No child PII in logs** — structured, redacted |
| Traces | OpenTelemetry → NR/Cloud Trace | Trace read path end-to-end |

**Rule:** Every alert must have a runbook link and a clear owner.

**Alert tiers:**
- **P1** — SLO burn, user-facing outage → page on-call
- **P2** — Degraded, error budget at risk → Slack + ticket
- **P3** — Capacity warning → ticket only

**Dashboard hierarchy:**
1. Executive: SLO status, incident count
2. Service: per-team golden signals
3. Debug: deep-dive for on-call (pod metrics, DB connections, queue depth)

---

### Q11: How do you tune alerts to reduce fatigue?

**Answer:**
1. **Alert on symptoms, not causes** — "checkout error rate > 1%" not "CPU > 80%"
2. **Multi-window burn rates** for SLOs (Google SRE workbook pattern)
3. **Require `for:` duration** — 5 min sustained, not 1 spike
4. **Inhibition rules** — suppress node alerts when cluster is draining
5. **Weekly alert review** — kill alerts that never led to action
6. **Track signal-to-noise** — ratio of actionable pages to total pages

Target: < 2 actionable pages per on-call shift per engineer.

---

## CI/CD & IaC security

### Q12: How do you secure a CI/CD pipeline deploying to GKE?

**Answer:**
1. **OIDC federation** — GitHub Actions authenticates to GCP without long-lived keys
2. **Least-privilege deploy SA** — can only deploy to specific namespaces/clusters
3. **Branch protection** — required reviews, signed commits, status checks
4. **Image scanning** in CI — block critical CVEs
5. **Binary Authorization** — only CI-signed images deploy to prod
6. **Separate pipelines** per environment; prod requires approval gate
7. **Secrets** in GitHub Encrypted Secrets or GCP Secret Manager — never in repo

---

### Q13: Terraform plan shows unexpected destroy of a Cloud SQL instance. What do you do?

**Answer:**
**Stop. Do not apply.**

1. Check if someone changed resource name/label forcing replacement
2. Review `lifecycle { prevent_destroy = true }` — should be on stateful resources
3. Compare state vs reality (`terraform state list`, `gcloud sql instances describe`)
4. If state corruption — restore state from GCS versioning
5. If config error — fix PR, re-plan
6. Post-incident: add Checkov policy, require two reviewers for data-tier modules

**Never** `terraform apply -auto-approve` on production data stores.

---

## Compliance (SOC 2, COPPA, FERPA)

### Q14: How does COPPA affect infrastructure decisions?

**Answer:**
COPPA regulates collection of personal information from children under 13.

**Infrastructure implications:**
| Area | Requirement | Implementation |
|---|---|---|
| Data minimization | Collect only what's needed | Separate telemetry from PII stores |
| Access control | Limit who can see child data | IAM + audit logs + JIT access |
| Encryption | Protect data at rest and in transit | TLS everywhere; CMEK for sensitive buckets |
| Retention | Delete when no longer needed | GCS lifecycle policies; DB retention jobs |
| Vendor management | DPAs with third parties | Document sub-processors for SOC 2 |

**SRE role:** Ensure logging/monitoring doesn't accidentally capture names, emails, or reading history in plaintext. Partner with legal on data flow diagrams.

---

### Q15: What's your experience preparing infrastructure evidence for SOC 2 audits?

**Answer:**
SOC 2 Trust Service Criteria map to infra controls:

| Criteria | Evidence |
|---|---|
| CC6.1 (Logical access) | IAM policies, access review logs, MFA enforcement |
| CC6.6 (Encryption) | TLS configs, CMEK settings, Cloud SQL encryption |
| CC7.2 (Monitoring) | Alert configs, incident tickets, post-mortems |
| CC8.1 (Change management) | PR history, Terraform plans, deploy approvals |

**Automation approach:**
- Terraform as source of truth
- Weekly export via Cloud Asset Inventory
- Store in evidence bucket with retention
- Map each control to a script that generates the artifact

**Interview line:** "I treat audit prep as continuous compliance, not a two-week scramble."

---

## Data platform (preferred skills)

### Q16: How would you operate Airflow/Dagster as a platform service?

**Answer:**
**Treat DAGs like microservices:**

- **SLOs:** scheduler uptime, DAG success rate, queue latency
- **Isolation:** separate namespaces/queues per team; resource quotas
- **Observability:** per-DAG metrics, SLA misses alert to owning team
- **Deploy:** GitOps for DAG code; CI validates DAG integrity (`airflow dags test`)
- **Scaling:** Celery/Kubernetes executor with autoscaling workers
- **Security:** connections stored in Secret Manager; no credentials in DAG repos

**On-call split:** platform pages for scheduler down; team pages for their DAG failures.

---

### Q17: What is PromRelay and when would you use it?

**Answer:**
PromRelay (or similar) forwards Prometheus metrics between environments or to centralized alerting systems — useful when:
- Multiple clusters need unified alerting
- You can't expose Prometheus directly to central SIEM
- You need fan-out to multiple destinations (PagerDuty + long-term storage)

**SRE use case at Epic:** Aggregate GKE cluster metrics from prod/staging into a single Alertmanager with environment labels, route P1 prod alerts to on-call and staging alerts to Slack only.

---

## Scenario / system design

### Q18: Epic is migrating from Jenkins to GitHub Actions + ArgoCD. What's your migration plan?

**Answer:**
**Phase 1 — Assess (2 weeks)**
- Inventory all Jenkins jobs, secrets, deploy targets
- Identify critical paths (prod deploy, data pipelines)

**Phase 2 — Parallel run (4–6 weeks)**
- Build GHA workflows for non-prod first
- ArgoCD apps for staging; validate GitOps flow
- Keep Jenkins as fallback

**Phase 3 — Cutover**
- Prod deploy via ArgoCD with manual sync approval
- Migrate secrets to GCP SM + GHA OIDC
- Decommission Jenkins jobs one team at a time

**Risks:** secret sprawl, missed cron jobs, different rollback behavior
**Mitigation:** deploy parity checklist, shadow deploys, rollback drill

---

### Q19: How do you balance reliability, velocity, and cost?

**Answer:**
Use **error budgets** as the negotiation tool:

- High budget remaining → teams can ship faster, take more risk
- Budget exhausted → freeze features, focus on stability and debt
- Cost: right-size monthly review — GKE node pools, idle resources, storage lifecycle

**Example trade-off:** Running 3 AZs vs 2 — calculate cost of extra AZ vs cost of outage during school peak hours. For a kids' ed-tech app, peak-hour availability often wins.

---

### Q20: Write a Terraform snippet for a private GKE node pool with Workload Identity.

**Answer:**
```hcl
resource "google_container_cluster" "primary" {
  name     = "epic-prod"
  location = "us-central1"

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = true
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }
}

resource "google_container_node_pool" "app" {
  cluster  = google_container_cluster.primary.name
  location = "us-central1"

  node_config {
    machine_type = "e2-standard-4"
    service_account = google_service_account.gke_nodes.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]

    workload_metadata_config {
      mode = "GKE_METADATA"
    }
  }
}
```

Explain verbally: private nodes, WI enabled, node SA has minimal roles (logging/monitoring only), app SAs get per-service permissions.
