variable "cluster_name" {
  description = "Name of the local Kind Kubernetes cluster."
  type        = string
  default     = "idp-local"
}

variable "gitops_repo_url" {
  description = "Git repository URL containing ArgoCD GitOps manifests."
  type        = string
  default     = "https://github.com/aldairLJ/platform-idp.git"
}

variable "gitops_target_revision" {
  description = "Git branch, tag, or commit for ArgoCD root application."
  type        = string
  default     = "HEAD"
}

variable "gitops_apps_path" {
  description = "Path within the Git repository where ArgoCD Application manifests live."
  type        = string
  default     = "gitops/apps"
}
