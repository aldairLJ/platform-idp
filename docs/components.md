# Platform IDP — Detailed Component & Technical Reference

## High-Level Architecture & Flow

1. **Provisioning (`make up`):** Terraform creates a 3-node local Kubernetes cluster in Docker (Kind), installs **ArgoCD**, and deploys the `root-app` **App of Apps**.
2. **GitOps Sync:** ArgoCD watches `gitops/apps/` on GitHub (`main`) and automatically reconciles all platform add-ons (`ingress-nginx`, `kube-prometheus-stack`) and application workloads (`sample-api`).
3. **Golden Path CI/CD:** Pushing changes to `apps/sample-api/` triggers GitHub Actions to lint, test, scan for CVEs with **Trivy**, build and push a multi-arch (`amd64` + `arm64`) container image to **GHCR**, and commit the new image SHA back to `gitops/manifests/sample-api/deployment.yaml` (`[skip ci]`).
4. **Observability & Access:** Prometheus discovers `ServiceMonitor`s across namespaces and scrapes `/metrics` from `sample-api`; **NGINX Ingress** exposes **Grafana** locally at `http://grafana.localhost`.

---

## 1. CLI Automation & Developer Self-Service

- **[Makefile](../Makefile)**
  - `CLUSTER_NAME ?= idp-local` sets the default Kind cluster name.
  - `make up`: runs `terraform init` and `terraform apply -auto-approve` inside `terraform/`.
  - `make down`: runs `terraform destroy -auto-approve`, with a fallback (`kind delete cluster` + state/kubeconfig cleanup) if the cluster API is unreachable (e.g., after a Docker restart).
  - `make status`: verifies Docker daemon, Kind clusters, and `kubectl get nodes`.
  - `make new-app NAME=<service>`: invokes `scripts/new-service.sh` to scaffold a new microservice.
- **[scripts/new-service.sh](../scripts/new-service.sh)**
  - Validates lowercase hyphenated service names (`^[a-z][a-z0-9-]*$`).
  - Clones the `sample-api` template into `apps/<name>/`, `gitops/manifests/<name>/`, `gitops/apps/<name>.yaml`, and `.github/workflows/<name>.yml`, rewriting identifiers automatically.

---

## 2. Infrastructure as Code (`terraform/`)

- **[terraform/versions.tf](../terraform/versions.tf)**
  - Pins Terraform `>= 1.5.0` and three providers: `tehcyx/kind` (`~> 0.6.0`), `hashicorp/kubernetes` (`~> 2.33.0`), and `hashicorp/helm` (`~> 2.16.0`).
- **[terraform/variables.tf](../terraform/variables.tf)** & **[terraform/outputs.tf](../terraform/outputs.tf)**
  - Parameterizes `cluster_name`, `gitops_repo_url` (`https://github.com/aldairLJ/platform-idp.git`), `gitops_target_revision` (`HEAD`), and `gitops_apps_path` (`gitops/apps`).
  - Outputs `cluster_name`, `endpoint`, and `kubeconfig_path`.
- **[terraform/main.tf](../terraform/main.tf)**
  - Provisions `kind_cluster.default` with **1 control-plane node** and **2 worker nodes**.
  - Uses `kubeadm_config_patches` to label the control-plane node `ingress-ready=true` and maps host ports `80` and `443` into the container so local Ingress traffic works without cloud load balancers.
- **[terraform/argocd.tf](../terraform/argocd.tf)**
  - Wires the `kubernetes` and `helm` providers to `kind_cluster.default` credentials.
  - Creates namespace `argocd` and installs the `argo-cd` Helm chart (`7.7.10`) with `--insecure` / `server.insecure = true` for local access.
  - Installs the `argocd-apps` Helm chart (`2.0.2`) to deploy `root-app` pointing recursively (`directory.recurse: true`) at `gitops/apps` with `automated` sync (`prune: true`, `selfHeal: true`).

---

## 3. Golden Path CI/CD & Security (`.github/workflows/`)

- **[.github/workflows/sample-api.yml](../.github/workflows/sample-api.yml)**
  - Path-filtered trigger on `main` (`apps/sample-api/**` or workflow changes) + `workflow_dispatch`, calling the reusable workflow with `sample-api` inputs and `contents: write` / `packages: write` permissions.
- **[.github/workflows/golden-path-ci.yml](../.github/workflows/golden-path-ci.yml)**
  - Reusable `workflow_call` pipeline executing:
    1. **Lint & Test:** Python `3.12`, `ruff check`, and `python -m pytest -v`.
    2. **Build & Trivy Gate:** Sets up QEMU (`docker/setup-qemu-action@v3`) + Buildx, builds a local image (`load: true`), and runs `aquasecurity/trivy-action@v0.36.0` failing on fixable `CRITICAL,HIGH` OS or Python library CVEs (`ignore-unfixed: true`, `exit-code: "1"`).
    3. **Multi-Arch Push:** Builds and pushes `linux/amd64,linux/arm64` images to `ghcr.io/aldairlj/platform-idp/sample-api:<sha>` and `:latest` (supporting both Apple Silicon and x86_64).
    4. **GitOps Bump:** Updates the image tag and `APP_VERSION` in `gitops/manifests/sample-api/deployment.yaml` and commits with `[skip ci]`.

---

## 4. Sample Microservice (`apps/sample-api/`)

- **[apps/sample-api/app/main.py](../apps/sample-api/app/main.py)**
  - FastAPI service exposing `GET /` (service metadata + `APP_VERSION`), `GET /health` (probe endpoint), and `GET /metrics` (Prometheus metrics via `prometheus-fastapi-instrumentator`).
- **[apps/sample-api/tests/test_main.py](../apps/sample-api/tests/test_main.py)**
  - `TestClient` unit tests validating `/`, `/health`, and `/metrics`.
- **[apps/sample-api/Dockerfile](../apps/sample-api/Dockerfile)** & **[apps/sample-api/requirements.txt](../apps/sample-api/requirements.txt)**
  - `python:3.12-slim` image running `apt-get upgrade -y` for OS security patches, installing unpinned patched dependencies, and running `uvicorn` on port `8000` as a non-root `app` user.

---

## 5. GitOps Manifests & Platform Add-Ons (`gitops/`)

- **[gitops/apps/namespaces.yaml](../gitops/apps/namespaces.yaml)** — Declaratively manages the `apps` namespace.
- **[gitops/apps/sample-api.yaml](../gitops/apps/sample-api.yaml)** — ArgoCD `Application` (`CreateNamespace=true`, `SkipDryRunOnMissingResource=true`) syncing `gitops/manifests/sample-api/`:
  - [deployment.yaml](../gitops/manifests/sample-api/deployment.yaml): 2 replicas, HTTP liveness/readiness probes on `/health`, CPU/memory requests & limits.
  - [service.yaml](../gitops/manifests/sample-api/service.yaml): `ClusterIP` on port `80` → `http` (`8000`).
  - [servicemonitor.yaml](../gitops/manifests/sample-api/servicemonitor.yaml): Scrapes `/metrics` every `15s`.
- **[gitops/apps/ingress-nginx.yaml](../gitops/apps/ingress-nginx.yaml)** — Deploys `ingress-nginx` (`4.11.3`) into `ingress-nginx` pinned to `ingress-ready: "true"` with `hostPort` enabled (`80`/`443`) and control-plane toleration.
- **[gitops/apps/monitoring.yaml](../gitops/apps/monitoring.yaml)** — Deploys `kube-prometheus-stack` (`65.8.1`) into `monitoring` with `ServerSideApply=true`, `serviceMonitorSelectorNilUsesHelmValues: false` (cross-namespace discovery), `admissionWebhooks.enabled: false` (clean ArgoCD syncs), and Grafana Ingress at `http://grafana.localhost` (`admin` / `admin`).

---

## 6. Documentation (`README.md`, `docs/`)

- **[README.md](../README.md)** — Quickstart, tech stack, UI access, and self-service usage.
- **[docs/architecture.md](architecture.md)** — Full Mermaid system diagram.
- **[docs/runbook.md](runbook.md)** — Week 1 status tracker (`P1-01` – `P1-07`) and troubleshooting notes.
