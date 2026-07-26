# GCP Internal 3-Tier Architecture

Terraform configuration for a private, internal-only 3-tier production architecture on Google Cloud Platform.

## Architecture

![GCP Internal 3-Tier Architecture](diagrams/gcp-internal-3tier-architecture.png)

Source files:
- [diagrams/gcp-internal-3tier-architecture.png](diagrams/gcp-internal-3tier-architecture.png) — architecture diagram image
- [diagrams/gcp-internal-3tier-architecture.svg](diagrams/gcp-internal-3tier-architecture.svg) — editable vector source
- [diagrams/gcp-internal-3tier-architecture.mmd](diagrams/gcp-internal-3tier-architecture.mmd) — Mermaid source

| AWS (reference) | GCP (this repo) |
|---|---|
| VPC + private subnets | VPC with GKE subnet, proxy-only subnet, Cloud SQL peering |
| Internal ALB | Internal HTTP(S) Load Balancer (GKE Ingress) |
| EKS (private) | GKE private cluster with Workload Identity |
| ECR | Artifact Registry |
| Secrets Manager | Secret Manager |
| RDS PostgreSQL Multi-AZ | Cloud SQL PostgreSQL (REGIONAL HA) |
| VPC Endpoints | Private Google Access |
| Client VPN | Cloud HA VPN + BGP |

## Quick Start

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your project values

terraform init
terraform plan
terraform apply
```

**Note:** The GKE cluster uses a private control-plane endpoint. Run `terraform apply` from a host that can reach the VPC (for example, over the HA VPN tunnel).

## Structure

```
terraform/
  apis.tf              # Enable required GCP APIs
  network.tf           # VPC, subnets, NAT, firewall
  gke.tf               # Private GKE cluster
  cloudsql.tf          # Cloud SQL PostgreSQL HA
  artifact-registry.tf # Container images
  iam.tf               # Service accounts and IAM bindings
  vpn.tf               # HA VPN to corporate network
  kubernetes.tf        # Web/app tiers, internal LB, HPA
  variables.tf
  outputs.tf
```
