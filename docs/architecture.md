# Architecture

## Goals

1. **Reproducible:** the entire platform comes up from an empty machine with one command.
2. **Git as the source of truth:** after bootstrap, nothing is changed in the cluster by hand.
3. **Resilient by design:** workloads survive pod and node failures; later stages prove it with chaos tests.
4. **Cloud-portable:** every component maps one-to-one to a managed cloud service.
5. **Free:** no cloud bills and no paid APIs.

## Layers

```mermaid
flowchart TB
    subgraph L1[Layer 1 - Infrastructure · Terraform]
        kind[kind cluster<br/>1 control plane + 2 workers]
    end
    subgraph L2[Layer 2 - Platform · Terraform + Helm]
        argocd[ArgoCD]
    end
    subgraph L3[Layer 3 - Workloads · GitOps]
        root[root app] --> demo[demo-api Application]
        demo --> deploy[Deployment · Service · PDB]
    end
    L1 --> L2 --> L3
```

| Layer | Managed by | Changes when |
|-------|-----------|--------------|
| Infrastructure | Terraform | Cluster shape changes (node count, ports) |
| Platform | Terraform (Helm) | ArgoCD is upgraded |
| Workloads | ArgoCD from Git | Any commit to `gitops/` or an app's `k8s/` folder |

Keeping Terraform out of the workload layer avoids two tools fighting over the same resources
(see [ADR-0003](adr/0003-terraform-bootstrap-only.md)).

## Deployment flow

```mermaid
sequenceDiagram
    participant Dev as Developer
    participant GH as GitHub
    participant CI as GitHub Actions
    participant Argo as ArgoCD
    participant K8s as Cluster

    Dev->>GH: Open PR
    GH->>CI: Run checks
    CI-->>GH: Tests, build, validation, scan
    Dev->>GH: Merge to main
    loop every 60s
        Argo->>GH: Poll for changes
    end
    Argo->>K8s: Apply new desired state
    K8s-->>Argo: Health status
```

## Reliability choices in the demo service

| Choice | Why |
|--------|-----|
| 2 replicas spread across worker nodes | One pod or node can fail without an outage |
| `PodDisruptionBudget` (minAvailable: 1) | Node drains never take the last replica |
| Rolling update with `maxUnavailable: 0` | Deploys never reduce capacity |
| Separate liveness and readiness probes | Restart hung processes; stop routing to pods that aren't ready |
| CPU and memory requests and limits | Predictable scheduling; one noisy pod can't starve a node |

## Security choices

| Choice | Why |
|--------|-----|
| Non-root user (UID 10001), all capabilities dropped | Limits the blast radius of a compromised container |
| Read-only root filesystem | Attackers can't write tools or modify code at runtime |
| `seccompProfile: RuntimeDefault`, no privilege escalation | Blocks dangerous syscalls and setuid tricks |
| Multi-stage Docker build on a slim base | Smaller image, fewer packages to patch |
| Trivy config scan in CI | Misconfigurations fail the build before they reach the cluster |

## Known limitations (intentional for a local setup)

- ArgoCD runs without HA or SSO, and its UI is reached through `kubectl port-forward`.
- Terraform state is local. In a team setting it would live in a remote backend (S3 + DynamoDB lock, or Azure Storage).
- Images are loaded straight into kind rather than pushed to a registry.
