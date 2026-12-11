# Self-Service Internal Developer Platform (IDP)

A 100% free, open-source local **Internal Developer Platform** built with **Kind**, **Terraform**, **ArgoCD**, **GitHub Actions**, **Trivy**, **NGINX Ingress**, and **Prometheus + Grafana**.

## Architecture

```mermaid
flowchart LR
    Dev["Developer (git push / make new-app)"] --> GH["GitHub Repo"]
    GH --> GHA["GitHub Actions (Ruff + Pytest + Trivy)"]
    GHA -->|"Multi-arch push"| GHCR["GHCR"]
    GHA -->|"Bump image tag"| GH
    GH -->|"App-of-Apps Sync"| Argo["ArgoCD"]
    Argo --> Apps["apps/ (FastAPI + ServiceMonitor)"]
    Argo --> Mon["monitoring/ (Prometheus + Grafana)"]
    Argo --> Ing["ingress-nginx (localhost:80/443)"]
    GHCR --> Apps
    Mon -->|"Scrapes /metrics"| Apps
```

See [docs/architecture.md](docs/architecture.md) for the full diagram.

## Tech Stack

| Layer | Tool | Purpose |
|---|---|---|
| Local Kubernetes | Kind (`v1.31.0`) | 1 control-plane + 2 worker nodes in Docker |
| IaC | Terraform (`tehcyx/kind`, `helm`, `kubernetes`) | Single-command cluster & ArgoCD bootstrap |
| GitOps | ArgoCD (App-of-Apps) | Declarative auto-sync from `gitops/apps/` |
| CI/CD & Security | GitHub Actions + Trivy + GHCR | Lint, unit tests, CVE scan, multi-arch image push |
| Ingress | `ingress-nginx` | Local routing on ports `80`/`443` |
| Observability | `kube-prometheus-stack` | Prometheus metrics scraping & Grafana dashboards |

## Prerequisites

- Docker Desktop (running)
- `kind`, `kubectl`, `helm`, `terraform`

## Quickstart

```bash
# 1. Verify local prerequisites
make status

# 2. Provision 3-node Kind cluster + ArgoCD + GitOps stack
make up

# 3. Tear down everything cleanly
make down
```

## Accessing Platform UIs

- **Grafana**: Open [http://grafana.localhost](http://grafana.localhost) (`admin` / `admin`)
- **ArgoCD**:
  ```bash
  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
  kubectl port-forward svc/argocd-server -n argocd 8080:80
  ```
  Open [http://localhost:8080](http://localhost:8080) (`admin` + decoded password).

## Self-Service Golden Path (New Microservice)

Scaffold a new FastAPI service with Dockerfile, unit tests, Kubernetes manifests, `ServiceMonitor`, ArgoCD `Application`, and GitHub Actions CI/CD in one command:

```bash
make new-app NAME=orders-api
git add . && git commit -m "feat: add orders-api" && git push
```

## Repository Structure

```text
.
├── .github/workflows/   # Reusable Golden Path CI/CD & per-app workflows
├── apps/                # Microservice source code (sample-api)
├── docs/                # Architecture diagrams
├── gitops/
│   ├── apps/            # ArgoCD App-of-Apps definitions
│   └── manifests/       # Kubernetes Deployments, Services, ServiceMonitors
├── scripts/             # Self-service developer scaffolding scripts
└── terraform/           # Kind cluster + ArgoCD Helm bootstrap
```
