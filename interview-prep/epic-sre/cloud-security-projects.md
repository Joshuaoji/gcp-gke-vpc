# Cloud Security Projects — Epic Kids SRE Context

Projects ranked by **impact vs. effort** for a kids' reading platform on GCP/GKE. These map directly to JD responsibilities: *secrets management, IAM policies, network segmentation, vulnerability management, access reviews, audit-evidence flows, incident-response readiness*.

---

## Tier 1 — High impact, realistic first-quarter wins

### 1. Secrets Management Hardening (Secret Manager + GKE)

**Problem:** Long-lived credentials in env vars, K8s Secrets, or CI variables are a common audit finding and incident source.

**Scope:**
- Migrate all app/CI secrets to **GCP Secret Manager**
- Bind access via **Workload Identity** (no JSON key files on nodes)
- Enable **secret rotation** for DB passwords and API keys
- Add CI policy: block merges that introduce plaintext secrets (GitHub secret scanning + pre-commit)

**Success metrics:**
- 100% of production secrets in Secret Manager
- Zero service account keys in repos or node filesystems
- Rotation runbook tested quarterly

**Jira epic name:** `SEC-001: Centralize and rotate production secrets`

---

### 2. IAM Least-Privilege Baseline

**Problem:** Overly broad project-level roles (`roles/editor`, `roles/owner`) and stale human access.

**Scope:**
- Inventory all human and workload identities
- Replace broad roles with **custom roles** or scoped predefined roles
- Enforce **group-based access** via Google Workspace / Cloud Identity
- Enable **IAM Recommender** + quarterly access reviews
- Document break-glass procedure for emergencies

**Success metrics:**
- No standing `Owner`/`Editor` for engineers in production
- Access review completed with evidence exported for SOC 2

**Jira epic name:** `SEC-002: IAM least-privilege and quarterly access review`

---

### 3. Network Segmentation for GKE + Data Tier

**Problem:** Flat VPC where any compromised pod can reach any service.

**Scope:**
- Segment VPC: **ingress**, **app compute**, **data**, **management**
- **GKE NetworkPolicies**: default-deny, allow only required paths (web → app → Cloud SQL)
- **Private GKE** cluster + **private Cloud SQL** (no public IPs)
- **Cloud Armor** or internal LB restrictions for admin surfaces
- Firewall rules scoped to corporate CIDR + service mesh identity where applicable

**Success metrics:**
- Network diagram approved by security
- Penetration test or internal red-team validates lateral movement is blocked

**Jira epic name:** `SEC-003: Zero-trust network segmentation for production`

---

### 4. Vulnerability Management Pipeline

**Problem:** Container and OS CVEs discovered reactively during audits.

**Scope:**
- Enable **Artifact Analysis** / **Container Analysis** on all images in Artifact Registry
- Integrate **Trivy** or **Snyk** in CI — block deploy on critical CVEs
- **GKE auto-upgrade** + node image patching SLO
- Weekly vulnerability dashboard for platform team

**Success metrics:**
- Mean time to patch critical CVEs < 7 days
- 0 critical unpatched images in production

**Jira epic name:** `SEC-004: Automated container vulnerability scanning and remediation`

---

## Tier 2 — Compliance-aware (SOC 2 / COPPA / FERPA)

### 5. Audit Evidence Automation (SOC 2)

**Problem:** Manual screenshot collection for auditors every quarter.

**Scope:**
- Terraform + org policies as source of truth
- Export evidence: IAM policies, firewall rules, encryption settings, backup configs
- **Cloud Asset Inventory** + **Security Command Center** dashboards
- Store evidence in restricted GCS bucket with retention policy

**Success metrics:**
- Auditor evidence package generated in < 2 hours
- Control mapping document (CC6, CC7, CC8) linked to GCP resources

**Jira epic name:** `COMP-001: Automate SOC 2 infrastructure evidence collection`

---

### 6. Data Classification & PII Boundary Controls (COPPA/FERPA)

**Problem:** Children's data requires stricter handling than generic app data.

**Scope:**
- Tag GCS buckets and BigQuery datasets by sensitivity (`child-pii`, `educator-data`, `telemetry`)
- **VPC Service Controls** perimeter around data warehouse + PII stores
- **DLP API** sampling on logs and exports
- Ensure observability stack **does not log PII** (structured logging standards + scrubbing)

**Success metrics:**
- Data inventory with owner per dataset
- DLP policy alerts integrated into on-call
- Log redaction verified by automated tests

**Jira epic name:** `COMP-002: COPPA/FERPA data boundary and log redaction`

---

### 7. Break-Glass & Privileged Access Management

**Problem:** Emergency prod access without audit trail.

**Scope:**
- **Just-in-time (JIT) access** via Entitle, PAM, or custom workflow
- All prod kubectl / SSH sessions logged
- **Binary Authorization** for production deploys (only signed images from approved CI)

**Success metrics:**
- 100% of prod access is time-bound and logged
- Unauthorized image deploy blocked in staging test

**Jira epic name:** `SEC-005: JIT privileged access and Binary Authorization`

---

## Tier 3 — Mature platform security (6+ months)

### 8. Incident Response Runbooks + Tabletop Exercises

- Playbooks: credential leak, DDoS, data exfiltration, ransomware on backup
- Integrate with PagerDuty/Opsgenie escalation
- Quarterly tabletop with engineering + legal

### 9. Supply Chain Security

- SLSA Level 2+ build pipelines
- Signed commits, protected branches, OIDC to GCP (no long-lived CI keys)
- SBOM generation per release

### 10. Security Observability

- **Cloud Audit Logs** → SIEM (Chronicle, Splunk, or Datadog)
- Alerts: IAM policy changes, firewall rule changes, new external IPs, failed auth spikes
- UEBA for admin accounts

---

## What to say in interviews

> "For a COPPA-regulated kids' platform, I'd prioritize secrets hygiene, network segmentation, and ensuring observability doesn't become a PII leak vector. I'd pair technical controls with audit evidence automation so SOC 2 isn't a quarterly fire drill."
