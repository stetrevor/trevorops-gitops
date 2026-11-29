# trevorops-gitops — Stateless Multi-Cluster GitOps & Zero-Secret Control Plane

Declarative Kubernetes control plane powering [learn-auth](https://github.com/stetrevor/learn-auth) across both cost-optimized single-node **k3s** (`cluster-k3s/`) and managed **Amazon EKS Auto Mode** (`clusters-eks/`), built with **Terraform**, **Flux CD**, **Kustomize Components**, **External Secrets Operator**, and **Traefik v3**.

---

## Architectural Highlights

* **Zero-Secret Git Repository:** Contains zero `.env` files or encrypted secret blobs. **External Secrets Operator (ESO)** authenticates via AWS IAM Instance Profiles (k3s) or **EKS Pod Identity** (`aws_eks_pod_identity_association`) to inject runtime parameters directly from AWS SSM Parameter Store into Kubernetes `Secret`s.
* **Stateless Flux Bootstrap:** Terraform provisions AWS infrastructure and installs `flux2` + `flux2-sync` via Helm/CLI rather than `flux_bootstrap_git`, keeping this repository free of ~15,000 lines of auto-generated `gotk-components.yaml` commits.
* **Ordered CRD Reconciliation DAG:** Flux `Kustomization` stages enforce `dependsOn` + `wait: true` (`infra-sources` -> `infra-controllers` -> `infra-configs` -> `learn-auth-app`), guaranteeing operators register their CRDs before custom resources (`ClusterSecretStore`, `ExternalSecret`, `Certificate`) are applied.
* **Substrate-Agnostic Kustomize Components:** Shared manifests live once in `core/`, while `profiles/k3s` and `profiles/eks-automode` inject substrate-specific overrides (such as EKS Auto Mode's native `eks.amazonaws.com/nlb` `loadBalancerClass`).

---

## GitOps & Secret Reconciliation Architecture

```mermaid
flowchart TB
    subgraph Bootstrap["Ephemeral Cluster Lifecycle (Terraform + Taskfile OIDC)"]
        TF["Terraform (VPC, EC2/k3s or EKS Auto Mode, IAM)"]
        FluxBoot["Flux2 Helm / CLI Bootstrap + kubectl wait Gates"]
        TF --> FluxBoot
    end

    subgraph GitOps["Flux CD Reconciliation DAG (trevorops-gitops)"]
        Repo["GitRepository (trevorops-gitops)"]
        S1["1. infra-sources<br/>(HelmRepositories)"]
        S2["2. infra-controllers<br/>(ESO, cert-manager + CRDs)"]
        S3["3. infra-configs<br/>(ClusterSecretStore, Traefik, TLS)"]
        S4["4. learn-auth-app<br/>(Core + Cluster Profile)"]

        Repo --> S1 --> S2 --> S3 --> S4
    end

    subgraph Secrets["Zero-Secret Runtime Injection"]
        SSM["AWS SSM Parameter Store<br/>(/learn-auth/prod/*)"]
        ESO["External Secrets Operator<br/>(IAM / EKS Pod Identity)"]
        K8sSec["Kubernetes Secrets<br/>(learn-auth-secret, ghcr-secret)"]

        SSM -->|GetParametersByPath| ESO --> K8sSec --> S4
    end

    FluxBoot --> Repo
```

---

## FinOps Cost Discipline & Cluster Trade-Offs

To eliminate idle cloud spend while preserving one-command reproducibility, demo clusters are provisioned on demand and torn down daily via `Taskfile.yml` and GitHub Actions OIDC (`cluster-lifecycle.yaml`).

| Deployment Topology | Compute & Control Plane (`us-east-1`) | Networking & Storage | Est. Monthly Cost (24/7) | Ephemeral Demo Cost (2–4 hrs/day) | Architectural Fit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Single-Node k3s (`cluster-k3s`)** | 1x `t3.medium` EC2 ($30.37/mo) + embedded k3s control plane ($0) | Host networking + Cloudflare DNS ($0) + EBS gp3 (~$2.50/mo) | **~$35 / mo** | **~$3–$6 / mo** | Dev/staging, portfolio demos, and early-stage workloads under ~150 req/s (~80% savings vs. EKS). |
| **Managed EKS Auto Mode (`clusters-eks`)** | EKS Control Plane ($73.00/mo) + managed EC2 nodes + ~12% Auto Mode fee (~$68/mo) | AWS NLB + Public IPv4 (~$20/mo) + NAT Gateway (~$33/mo) | **~$180 / mo** | **~$12–$24 / mo** | Production SLAs requiring Multi-AZ control plane HA, EKS Pod Identity, and automated node consolidation. |

---

## Repository Structure

```text
trevorops-gitops/
├── core/                       # Shared Kustomize base (deployments, services, IngressRoutes, ExternalSecrets)
├── profiles/
│   ├── k3s/                    # Kustomize Component: k3s secret store & local ingress overrides
│   └── eks-automode/           # Kustomize Component: EKS Pod Identity store & eks.amazonaws.com/nlb class
├── cluster-k3s/
│   ├── terraform/              # EC2, IAM instance profile, Cloudflare DNS & k3s bootstrap
│   └── manifests/              # Root Flux Kustomization DAG for k3s
├── clusters-eks/
│   ├── terraform/              # VPC, EKS Auto Mode & Pod Identity associations
│   └── manifests/              # Root Flux Kustomization DAG for EKS
├── Taskfile.yml                # Automated up / wait / NLB-drain / down lifecycle tasks
└── .github/workflows/          # OIDC-authenticated cluster lifecycle & Kustomize validation
```