# ADR-0003: Terraform for bootstrap only, Git for everything after

- **Status:** Accepted
- **Date:** 2026-12-29

## Context

Terraform can manage Kubernetes resources directly, and so can ArgoCD. If both manage the same
resources, they overwrite each other's changes and state drifts.

## Decision

Draw a clear line between the two tools:

- **Terraform** owns what must exist *before* GitOps can work: the cluster, ArgoCD itself, and the
  single root Application.
- **ArgoCD** owns everything running *on* the cluster, defined in Git.

## Consequences

- Each resource has exactly one owner, so there are no fights between tools.
- Terraform runs rarely (cluster changes, ArgoCD upgrades); day-to-day changes are Git commits.
- Monitoring, chaos tooling and the remediation service in later stages are added as ArgoCD
  Applications, not Terraform resources.
- Trade-off: a full rebuild needs Terraform *and* a reachable Git repository.
