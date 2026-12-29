output "cluster_name" {
  description = "Name of the kind cluster."
  value       = kind_cluster.this.name
}

output "kubeconfig_path" {
  description = "Kubeconfig written for the cluster."
  value       = kind_cluster.this.kubeconfig_path
}

output "next_steps" {
  description = "How to reach the platform."
  value       = <<-EOT
    ArgoCD UI:      make argocd-ui   ->  https://localhost:8443  (user: admin, password: make argocd-password)
    Demo API:       http://localhost:8080
  EOT
}
