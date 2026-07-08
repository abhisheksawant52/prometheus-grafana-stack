# Prometheus + Grafana Stack

A deployable, production-leaning monitoring stack — an umbrella Helm chart,
alerting rules, Grafana dashboards, and Kustomize-managed Kubernetes manifests.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/abhisheksawant52/prometheus-grafana-stack/actions/workflows/ci.yml/badge.svg)](https://github.com/abhisheksawant52/prometheus-grafana-stack/actions/workflows/ci.yml)
[![Helm](https://img.shields.io/badge/Helm-3.x-0F1689.svg)](https://helm.sh/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-1.24%2B-326CE5.svg)](https://kubernetes.io/)

## Overview

This repository packages everything needed to stand up observability on a
Kubernetes cluster: metrics collection with Prometheus, visualization with
Grafana, alerting rules for cluster/node/SLO signals, and hardened first-party
manifests. It is aimed at platform and SRE teams who want an opinionated,
version-controlled starting point rather than a pile of ad-hoc `kubectl apply`
commands.

The Prometheus and Grafana workloads themselves come from well-maintained
upstream charts, pulled in as dependencies of a thin umbrella chart so you
control configuration in one place. Supporting resources (namespace, RBAC,
network policies, exporters, bundled dashboards) live as plain manifests under
`k8s/` with dev and prod overlays.

## Architecture

```mermaid
flowchart LR
    subgraph Sources
        NE[node-exporter]
        KSM[kube-state-metrics]
        BB[blackbox-exporter]
        APP[Application /metrics]
    end
    NE --> P[Prometheus]
    KSM --> P
    BB --> P
    APP --> P
    P -->|PromQL| G[Grafana]
    P -->|fires alerts| AM[Alertmanager]
    AM -->|notifications| R[(Receivers: Slack / PagerDuty / email)]
    G --> U((Users / Dashboards))
```

Components:

- **Prometheus** — scrapes exporters and application targets, evaluates
  recording and alerting rules, stores time-series data.
- **Grafana** — queries Prometheus and renders the bundled dashboards.
- **Alertmanager** — deduplicates and routes alerts to receivers.
- **Exporters** — node-exporter, kube-state-metrics, and a first-party
  blackbox-exporter for synthetic HTTP probes.

## Features

- Umbrella Helm chart wiring Prometheus + Grafana with one set of values.
- Per-environment `values-dev.yaml` / `values-prod.yaml` overrides.
- `PrometheusRule` CRD-format alerting/recording rules for Kubernetes apps,
  nodes, and API SLOs.
- Three importable Grafana dashboards (cluster overview, node exporter, API SLO).
- Kustomize base + dev/prod overlays with namespace, RBAC, NetworkPolicy, and a
  hardened blackbox-exporter Deployment.
- Grafana admin credentials sourced from an existing Secret (no plaintext).
- CI that lints YAML, lints/renders the Helm chart, and validates manifests with
  kubeconform.

## Tech Stack

Prometheus · Grafana · Alertmanager · Helm 3 · Kustomize · Kubernetes 1.24+

## Getting Started

### Prerequisites

- Kubernetes cluster (v1.24+) and `kubectl`
- `helm` v3.12+
- `kustomize` or `kubectl kustomize`

### Deploy

```bash
# 1. Add upstream chart repositories (dependencies of the umbrella chart)
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

# 2. Create the Grafana admin secret referenced by values.yaml
kubectl create namespace monitoring
kubectl -n monitoring create secret generic grafana-admin \
  --from-literal=admin-user=admin \
  --from-literal=admin-password='<strong-password>'

# 3. Resolve chart dependencies and install
helm dependency update charts/prometheus-grafana
helm upgrade --install prometheus-grafana charts/prometheus-grafana \
  --namespace monitoring --create-namespace \
  -f charts/prometheus-grafana/values-dev.yaml

# 4. Apply supporting manifests (namespace, RBAC, exporters, policies)
kubectl apply -k k8s/overlays/dev
```

Common tasks are wrapped in the `Makefile`:

```bash
make help       # list targets
make lint       # yamllint + helm lint
make validate   # render helm chart + kustomize overlays (no cluster needed)
make template   # helm template with dev values
make install    # helm dependency update + upgrade --install
```

## Project Structure

```
.
├── charts/prometheus-grafana/     # umbrella Helm chart
│   ├── Chart.yaml                 # deps: prometheus + grafana subcharts
│   ├── values.yaml                # base configuration
│   ├── values-dev.yaml            # dev overrides
│   ├── values-prod.yaml           # prod overrides
│   └── templates/                 # _helpers.tpl, NOTES.txt, extra-scrape ConfigMap
├── prometheus/rules/              # PrometheusRule CRDs
│   ├── kubernetes-apps.rules.yml
│   ├── node.rules.yml
│   └── slo.rules.yml
├── grafana/dashboards/            # importable Grafana dashboards (JSON)
│   ├── cluster-overview.json
│   ├── node-exporter.json
│   └── api-slo.json
├── k8s/                           # Kustomize-managed manifests
│   ├── base/                      # namespace, RBAC, NetworkPolicy, exporter
│   └── overlays/{dev,prod}/       # replica/resource patches
├── docs/                          # installation & dashboard guides
├── Makefile                       # lint / validate / template / install
└── .github/workflows/ci.yml       # YAML lint, helm lint, kubeconform
```

## Configuration

Key values in `charts/prometheus-grafana/values.yaml`:

| Key                                   | Default            | Description                                        |
| ------------------------------------- | ------------------ | -------------------------------------------------- |
| `prometheus.server.retention`         | `15d`              | Metrics retention window.                          |
| `prometheus.server.persistentVolume`  | enabled, `20Gi`    | Prometheus TSDB persistence.                       |
| `prometheus.alertmanager.enabled`     | `true`             | Deploy Alertmanager alongside Prometheus.          |
| `grafana.admin.existingSecret`        | `grafana-admin`    | Secret holding Grafana admin user/password.        |
| `grafana.persistence`                 | enabled, `5Gi`     | Grafana state persistence.                         |
| `grafana.ingress.enabled`             | `false`            | Expose Grafana via an Ingress.                     |
| `extraScrapeConfigs.enabled`          | `true`             | Render the first-party extra-scrape ConfigMap.     |

Secret placeholders (create before install):

| Secret / key                          | Purpose                                    |
| ------------------------------------- | ------------------------------------------ |
| `grafana-admin` / `admin-user`        | Grafana admin username.                    |
| `grafana-admin` / `admin-password`    | Grafana admin password.                    |

## Deployment

Two workflows compose the deployment:

1. **Helm** installs Prometheus, Grafana, and Alertmanager from the umbrella
   chart. Choose sizing with `values-dev.yaml` or `values-prod.yaml`.
2. **Kustomize** applies first-party supporting manifests. The `dev` overlay
   uses a single exporter replica and small limits; the `prod` overlay scales
   replicas and raises resource limits.

```bash
kubectl apply -k k8s/overlays/dev     # development
kubectl apply -k k8s/overlays/prod    # production
```

See [docs/installation.md](docs/installation.md) and
[docs/dashboards.md](docs/dashboards.md) for full details.

## Contributing

Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) and our
[Code of Conduct](CODE_OF_CONDUCT.md).

## Security

Please report vulnerabilities as described in [SECURITY.md](SECURITY.md).

## License

Released under the [MIT License](LICENSE).
