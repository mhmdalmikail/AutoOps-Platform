# -----------------------------------------------------------------------------
# Layer 1: the cluster.
# A local multi-node Kubernetes cluster stands in for a managed service such as
# EKS or AKS, so the whole platform runs on a laptop for free.
# -----------------------------------------------------------------------------
resource "kind_cluster" "this" {
  name           = var.cluster_name
  wait_for_ready = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"

      # Exposes the demo-api NodePort on http://localhost:8080
      extra_port_mappings {
        container_port = 30080
        host_port      = 8080
        protocol       = "TCP"
      }
    }

    dynamic "node" {
      for_each = range(var.worker_count)
      content {
        role = "worker"
      }
    }
  }
}

provider "helm" {
  kubernetes {
    host                   = kind_cluster.this.endpoint
    client_certificate     = kind_cluster.this.client_certificate
    client_key             = kind_cluster.this.client_key
    cluster_ca_certificate = kind_cluster.this.cluster_ca_certificate
  }
}

# -----------------------------------------------------------------------------
# Layer 2: the GitOps engine.
# Terraform installs ArgoCD once; from then on Git is the source of truth for
# everything running in the cluster.
# -----------------------------------------------------------------------------
resource "helm_release" "argocd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  wait             = true
  timeout          = 600

  values = [file("${path.module}/values/argocd.yaml")]
}

# -----------------------------------------------------------------------------
# Layer 3: the root application ("app of apps").
# One Application that points at gitops/apps. Every manifest added there is
# picked up and deployed automatically, with no further Terraform changes.
# -----------------------------------------------------------------------------
resource "helm_release" "root_app" {
  name       = "autoops-root"
  namespace  = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.argocd_apps_chart_version

  values = [templatefile("${path.module}/values/root-app.yaml.tftpl", {
    repo_url = var.gitops_repo_url
    revision = var.gitops_revision
  })]

  depends_on = [helm_release.argocd]
}
