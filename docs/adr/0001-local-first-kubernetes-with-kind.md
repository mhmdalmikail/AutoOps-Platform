# ADR-0001: Local-first Kubernetes with kind

- **Status:** Accepted
- **Date:** 2026-12-29

## Context

The platform must demonstrate production cloud patterns (multi-node clusters, GitOps, failure recovery)
while costing nothing to run and being easy for anyone to reproduce. A managed cluster such as EKS or AKS
costs money every hour it runs and needs a cloud account.

## Options considered

| Option | Pros | Cons |
|--------|------|------|
| EKS / AKS | Real managed service | Ongoing cost; needs a cloud account; slow to create and destroy |
| minikube | Popular, many add-ons | Single node by default; node-failure scenarios are awkward |
| k3d (k3s in Docker) | Very light | k3s differs from upstream Kubernetes in places |
| **kind** | Upstream Kubernetes, multi-node in seconds, used by the Kubernetes project's own CI, has a Terraform provider | No built-in load balancer |

## Decision

Use **kind** with one control-plane node and two worker nodes, provisioned through the `tehcyx/kind`
Terraform provider.

## Consequences

- Multi-node lets later chaos experiments kill a whole node while the service stays up.
- Upstream Kubernetes means manifests behave the same way on EKS or AKS.
- No cloud load balancer, so the demo service is exposed through a NodePort mapped to `localhost:8080`.
  In the cloud this becomes an ingress controller behind a managed load balancer.
