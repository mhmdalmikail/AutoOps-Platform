# AutoOps Platform

[![CI](https://github.com/mhmdalmikail/AutoOps-Platform/actions/workflows/ci.yml/badge.svg)](https://github.com/mhmdalmikail/AutoOps-Platform/actions/workflows/ci.yml)

**A self-healing, GitOps-driven Kubernetes platform that runs entirely on a laptop, for $0.**

Push code, and the platform builds it, deploys it, watches it, breaks it on purpose, and fixes itself.
The design mirrors a production cloud setup (EKS/AKS, Terraform, GitOps, observability, chaos engineering)
using free, local equivalents so anyone can clone it and run it with one command.

> **Status:** Stage 1 of 4 complete: infrastructure as code, GitOps and CI. See the [roadmap](#roadmap).

---

## Architecture

```mermaid
flowchart LR
    dev([Developer]) -->|git push| gh[GitHub repo]
    gh -->|PR checks| ci[GitHub Actions<br/>test · build · validate · scan]

    subgraph laptop[Laptop - kind cluster]
        direction LR
        tf[Terraform] -->|creates| cluster[(3-node<br/>Kubernetes)]
        tf -->|installs| argo[ArgoCD]
        argo -->|syncs every 60s| apps[demo-api<br/>2 replicas]
    end

    gh -->|watched by| argo
    user([User]) -->|localhost:8080| apps
```

**How it works**

1. **Terraform** creates a 3-node Kubernetes cluster with kind and installs ArgoCD with Helm.
2. Terraform then creates one **root ArgoCD Application** that watches [`gitops/apps/`](gitops/apps).
3. ArgoCD deploys every Application it finds there. Git becomes the single source of truth:
   manual changes to the cluster are reverted automatically (`selfHeal`), and anything deleted from Git
   is removed from the cluster (`prune`).
4. **GitHub Actions** tests the code, builds and smoke-tests the container, validates Terraform and
   Kubernetes manifests, and scans for security misconfigurations on every push.

More detail: [docs/architecture.md](docs/architecture.md).

---

## Quick start

### Prerequisites

| Tool | Purpose |
|------|---------|
| [Docker](https://docs.docker.com/get-docker/) | Runs the kind nodes and builds images |
| [kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation) | Local Kubernetes |
| [kubectl](https://kubernetes.io/docs/tasks/tools/) | Talks to the cluster |
| [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.6 | Provisions everything |

About 4 GB of free RAM is enough.

### Run it

```bash
git clone https://github.com/mhmdalmikail/AutoOps-Platform.git
cd AutoOps-Platform
make up
```

Then:

```bash
curl http://localhost:8080/api/orders/42   # the demo API
make status                                # ArgoCD apps + pods
make argocd-password                       # admin password
make argocd-ui                             # ArgoCD UI on http://localhost:8443
```

Tear it all down with `make down`. Run `make` to see every command.

### Try GitOps self-healing

```bash
kubectl -n demo scale deployment demo-api --replicas=0
# Within about a minute ArgoCD notices the drift from Git and restores 2 replicas.
kubectl -n demo get pods -w
```

---

## Repository layout

```
.
├── infra/terraform/        # Cluster, ArgoCD and root app as code
├── gitops/apps/            # ArgoCD Applications (app of apps)
├── apps/demo-api/          # Sample service: FastAPI + Prometheus metrics
│   ├── app/                #   source
│   ├── tests/              #   unit tests
│   └── k8s/                #   Kubernetes manifests (Kustomize)
├── docs/
│   ├── architecture.md
│   └── adr/                # Architecture Decision Records
└── .github/workflows/      # CI pipeline
```

---

## Local → cloud mapping

Every local component has a direct managed-cloud equivalent, so the same design moves to AWS or Azure
by swapping providers, not by redesigning.

| Concern | This project (local, free) | AWS | Azure |
|---------|---------------------------|-----|-------|
| Kubernetes | kind | EKS | AKS |
| Provisioning | Terraform | Terraform | Terraform |
| GitOps | ArgoCD | ArgoCD on EKS | ArgoCD / Flux on AKS |
| Container registry | Local image loaded into kind | ECR | ACR |
| Ingress | NodePort → localhost | ALB | Application Gateway |
| Metrics *(stage 2)* | Prometheus + Grafana | Managed Prometheus + Managed Grafana | Azure Monitor managed Prometheus + Managed Grafana |
| Logs *(stage 2)* | Loki | CloudWatch Logs | Log Analytics |

---

## Design decisions

Key choices are recorded as Architecture Decision Records:

- [ADR-0001: Local-first Kubernetes with kind](docs/adr/0001-local-first-kubernetes-with-kind.md)
- [ADR-0002: GitOps with ArgoCD and the app-of-apps pattern](docs/adr/0002-gitops-with-argocd.md)
- [ADR-0003: Terraform for bootstrap only, Git for everything after](docs/adr/0003-terraform-bootstrap-only.md)

---

## Roadmap

- [x] **Stage 1: Foundation.** Terraform-provisioned multi-node cluster, ArgoCD GitOps, hardened demo service, CI with tests, container smoke test, IaC validation and security scanning
- [ ] **Stage 2: Observability.** Prometheus, Grafana dashboards, Loki logs, SLO-based alerting
- [ ] **Stage 3: Chaos and self-healing.** Chaos Mesh experiments plus a remediation service that restarts, scales or rolls back automatically and reports to Discord
- [ ] **Stage 4: AI on-call engineer.** A local LLM (Ollama, no API costs) that reads alerts and logs and writes plain-English incident reports

---

## Cost

**$0.** Everything runs locally; CI uses the free GitHub Actions minutes for public repositories.
