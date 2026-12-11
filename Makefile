CLUSTER_NAME ?= idp-local

.PHONY: up down status new-app

up:
	@echo "Provisioning local IDP cluster ($(CLUSTER_NAME))..."
	cd terraform && terraform init && terraform apply -auto-approve

down:
	@echo "Tearing down local IDP cluster ($(CLUSTER_NAME))..."
	cd terraform && terraform destroy -auto-approve || (kind delete cluster --name $(CLUSTER_NAME) && rm -f terraform.tfstate terraform.tfstate.backup *-config)

status:
	@echo "=== Docker Status ==="
	@docker info --format 'Docker Server: {{.ServerVersion}}'
	@echo "=== Kind Clusters ==="
	@kind get clusters || true
	@echo "=== Kubernetes Nodes ==="
	@kubectl get nodes 2>/dev/null || echo "No active cluster reachable"

new-app:
	@if [ -z "$(NAME)" ]; then echo "Usage: make new-app NAME=<service-name>"; exit 1; fi
	@./scripts/new-service.sh $(NAME)
