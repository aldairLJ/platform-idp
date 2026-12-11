# Platform Architecture

```mermaid
flowchart LR
    Dev["Developer<br/>(git push / make new-app)"] --> GH["GitHub Repo<br/>(platform-idp)"]
    GH -->|"Triggers CI"| GHA["GitHub Actions<br/>(Ruff + Pytest + Trivy Scan)"]
    GHA -->|"Push multi-arch image<br/>(amd64 + arm64)"| GHCR["GitHub Container Registry<br/>(ghcr.io)"]
    GHA -->|"Auto-bump image SHA<br/>[skip ci]"| GH

    subgraph Kind["Local 3-Node Kind Cluster (Terraform)"]
        Argo["ArgoCD<br/>(App-of-Apps)"]
        Ingress["NGINX Ingress<br/>(localhost:80/443)"]
        App["apps namespace<br/>(sample-api + ServiceMonitor)"]
        Mon["monitoring namespace<br/>(Prometheus + Grafana)"]
    end

    GH -->|"Declarative GitOps Sync"| Argo
    GHCR -->|"Pull container image"| App
    Argo --> Ingress
    Argo --> App
    Argo --> Mon
    Mon -->|"Scrapes /metrics"| App
    Ingress -->|"grafana.localhost"| Mon
```
