provider "kind" {} # Initializes the Kind provider (uses your local Docker socket automatically).

resource "kind_cluster" "default" {
  name           = var.cluster_name # Cluster name from the variable
  wait_for_ready = true             # ells Terraform to wait until the Kubernetes control plane is healthy before finishing

  kind_config {
    kind        = "Cluster"                # Specifies that this is a Kind cluster configuration
    api_version = "kind.x-k8s.io/v1alpha4" # Specifies the API version for the Kind configuration

    node {
      role = "control-plane" # Designates this node as the control plane for the Kubernetes cluster

      kubeadm_config_patches = [ # Patches to customize the kubeadm configuration for the control plane node
        <<-EOT
        kind: InitConfiguration
        nodeRegistration:
          kubeletExtraArgs:
            node-labels: "ingress-ready=true"
        EOT
      ]

      extra_port_mappings { # Defines additional port mappings for the control plane node to expose services running in the cluster to the host machine
        container_port = 80
        host_port      = 80
        protocol       = "TCP"
      }

      extra_port_mappings { # Defines additional port mappings for the control plane node to expose services running in the cluster to the host machine
        container_port = 443
        host_port      = 443
        protocol       = "TCP"
      }
    }

    node { # Defines a worker node for the Kubernetes cluster
      role = "worker"
    }

    node { # Defines another worker node for the Kubernetes cluster
      role = "worker"
    }
  }
}
