output "cluster_name" {
  description = "Kind cluster name."
  value       = kind_cluster.default.name
}

output "endpoint" {
  description = "Kubernetes API server endpoint."
  value       = kind_cluster.default.endpoint
}

output "kubeconfig_path" {
  description = "Path to the generated kubeconfig file."
  value       = kind_cluster.default.kubeconfig_path
}
