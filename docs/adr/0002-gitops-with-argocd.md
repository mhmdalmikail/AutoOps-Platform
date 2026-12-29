# ADR-0002: GitOps with ArgoCD and the app-of-apps pattern

- **Status:** Accepted
- **Date:** 2026-12-29

## Context

Workloads need a deployment mechanism that is auditable, repeatable and able to correct drift,
for example someone running `kubectl edit` by hand or a chaos experiment deleting resources.

## Options considered

| Option | Pros | Cons |
|--------|------|------|
| `kubectl apply` from CI | Simple | CI needs cluster credentials; no drift correction; push-based |
| Flux | Lightweight, CNCF graduated | No built-in UI, which matters for a visual demo |
| **ArgoCD** | CNCF graduated, strong UI, automated sync with self-heal and prune | Heavier than Flux |

## Decision

Use **ArgoCD** with the **app-of-apps** pattern: Terraform creates a single root Application that
points at `gitops/apps/`, and every Application manifest in that folder is deployed automatically.
Automated sync with `selfHeal` and `prune` is on.

## Consequences

- **Pull-based:** the cluster pulls from Git, so CI never holds cluster credentials. That is a smaller attack surface.
- **Drift is corrected automatically,** which is the first layer of self-healing in this platform.
- **Adding a service is a pull request,** with no Terraform change needed.
- Git history is the deployment audit log, and rolling back is a `git revert`.
