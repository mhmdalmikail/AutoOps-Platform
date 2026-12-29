variable "cluster_name" {
  description = "Name of the local kind cluster."
  type        = string
  default     = "autoops"
}

variable "worker_count" {
  description = "Number of worker nodes. Two or more lets chaos experiments kill a node without a full outage."
  type        = number
  default     = 2

  validation {
    condition     = var.worker_count >= 1 && var.worker_count <= 5
    error_message = "worker_count must be between 1 and 5 to fit on a laptop."
  }
}

variable "argocd_chart_version" {
  description = "Version of the argo-cd Helm chart."
  type        = string
  default     = "7.7.11"
}

variable "argocd_apps_chart_version" {
  description = "Version of the argocd-apps Helm chart used for the root Application."
  type        = string
  default     = "2.0.2"
}

variable "gitops_repo_url" {
  description = "Git repository ArgoCD watches. Change this if you fork the project."
  type        = string
  default     = "https://github.com/mhmdalmikail/AutoOps-Platform.git"
}

variable "gitops_revision" {
  description = "Branch or tag ArgoCD tracks."
  type        = string
  default     = "main"
}
