# Platform IDP — Week 1 Status & Runbook

## Project Status (`P1-01` – `P1-07`)

| Step | Task | Status | Key Files | Notes |
|---|---|---|---|---|
| **P1-01** | Repo Scaffolding & Local Cluster | **Completed** | [Makefile](../Makefile), [.gitignore](../.gitignore), [README.md](../README.md) | `terraform/`, `gitops/`, `apps/`, `docs/`, `scripts/` created; Docker `29.9.3`, `kind`, `kubectl`, `helm`, `terraform` verified. |
| **P1-02** | Terraform Kind Cluster Provisioning | **Completed** | [terraform/versions.tf](../terraform/versions.tf), [terraform/variables.tf](../terraform/variables.tf), [terraform/main.tf](../terraform/main.tf), [terraform/outputs.tf](../terraform/outputs.tf) | 3-node Kind cluster (`idp-local`, K8s `v1.31.0`) with `80`/`443` port mappings and `ingress-ready=true` label. |
| **P1-03** | ArgoCD GitOps Bootstrap | **Completed** | [terraform/argocd.tf](../terraform/argocd.tf), [gitops/apps/namespaces.yaml](../gitops/apps/namespaces.yaml) | `argo-cd` and `argocd-apps` (`root-app`) deployed via Terraform Helm provider; auto-syncing `gitops/apps/`. |
| **P1-04** | Golden Path CI/CD Pipeline | **Completed** | [.github/workflows/golden-path-ci.yml](../.github/workflows/golden-path-ci.yml), [.github/workflows/sample-api.yml](../.github/workflows/sample-api.yml), [apps/sample-api/](../apps/sample-api/), [gitops/manifests/sample-api/](../gitops/manifests/sample-api/), [gitops/apps/sample-api.yaml](../gitops/apps/sample-api.yaml) | Ruff lint, `python -m pytest`, Trivy `v0.36.0` scan, multi-arch (`amd64` + `arm64`) GHCR push, and GitOps image tag auto-bump verified. |
| **P1-05** | Observability Stack Integration | **In Progress** | [gitops/apps/ingress-nginx.yaml](../gitops/apps/ingress-nginx.yaml), [gitops/apps/monitoring.yaml](../gitops/apps/monitoring.yaml), [gitops/manifests/sample-api/servicemonitor.yaml](../gitops/manifests/sample-api/servicemonitor.yaml) | `kube-prometheus-stack` & `ServiceMonitor` deployed; re-verifying `ingress-nginx` + `http://grafana.localhost` after Docker RAM increase. |
| **P1-06** | End-to-End Tear-Down & Rebuild Test | **In Progress** | [scripts/new-service.sh](../scripts/new-service.sh), [Makefile](../Makefile) | Self-service `make new-app NAME=<service>` template added; running `make down && make up` idempotency test. |
| **P1-07** | Architecture Diagram & README Polish | **Completed (Local)** | [docs/architecture.md](architecture.md), [README.md](../README.md) | Mermaid architecture diagram and polished README ready to commit & push. |

---

## Troubleshooting & Lessons Learned

1. **Apple Silicon (`arm64`) vs GitHub Actions (`amd64`)**
   - Kind on Apple Silicon runs `linux/arm64` nodes, so `amd64`-only GHCR images fail with `no match for platform in manifest: not found`.
   - **Fix:** Added `docker/setup-qemu-action@v3` and `platforms: linux/amd64,linux/arm64` to the GHCR push step in [.github/workflows/golden-path-ci.yml](../.github/workflows/golden-path-ci.yml).

2. **GHCR Package Visibility**
   - Newly pushed GHCR packages default to **Private**, causing `ErrImagePull` / `ImagePullBackOff` in Kind without pull secrets.
   - **Fix:** Set the GHCR package visibility to **Public** under GitHub → Packages → Package settings.

3. **Trivy CVE Gate**
   - Trivy (`aquasecurity/trivy-action@v0.36.0`) caught `HIGH` CVEs in pinned `starlette` and Debian base packages.
   - **Fix:** Unpinned `fastapi` in [apps/sample-api/requirements.txt](../apps/sample-api/requirements.txt) and added `apt-get upgrade -y` in [apps/sample-api/Dockerfile](../apps/sample-api/Dockerfile).

4. **`terraform destroy` After Docker Desktop Restart**
   - Restarting Docker Desktop stops the Kind node containers, causing `terraform destroy` to fail during state refresh (`EOF` from the Kubernetes API).
   - **Fix:** Start the Kind containers before running `make down`:
     ```bash
     docker start idp-local-control-plane idp-local-worker idp-local-worker2
     sleep 10
     make down && make up
     ```

5. **`kube-prometheus-stack` CRD Size in ArgoCD**
   - Prometheus Operator CRDs exceed standard Kubernetes annotation limits during client-side apply.
   - **Fix:** Enabled `ServerSideApply=true` in [gitops/apps/monitoring.yaml](../gitops/apps/monitoring.yaml).
