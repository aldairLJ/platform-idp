cat << 'EOF' > Makefile
CLUSTER_NAME ?= idp-local

.PHONY: up down status

up:
	@echo "Provisioning local IDP cluster ($(CLUSTER_NAME))..."
	cd terraform && terraform init && terraform apply -auto-approve

down:
	@echo "Tearing down local IDP cluster ($(CLUSTER_NAME))..."
	cd terraform && terraform destroy -auto-approve

status:
	@echo "=== Docker Status ==="
	@docker info --format 'Docker Server: {{.ServerVersion}}'
	@echo "=== Kind Clusters ==="
	@kind get clusters || true
	@echo "=== Kubernetes Nodes ==="
	@kubectl get nodes 2>/dev/null || echo "No active cluster reachable"
EOF