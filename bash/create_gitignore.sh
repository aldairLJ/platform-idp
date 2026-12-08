cat << 'EOF' > .gitignore
.terraform/
*.tfstate
*.tfstate.*
.terraform.lock.hcl
.DS_Store
EOF

cat << 'EOF' > README.md
# Self-Service Internal Developer Platform (IDP)

Local Internal Developer Platform built with Kind, Terraform, ArgoCD, GitHub Actions, Trivy, and Prometheus/Grafana.

## Quickstart
- `make status` — Check Docker, Kind clusters, and Kubernetes node status
- `make up` — Provision the local 3-node Kind cluster and core platform stack
- `make down` — Tear down all local cluster resources
EOF