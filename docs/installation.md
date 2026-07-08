# Installation

This guide covers deploying the Prometheus + Grafana stack via the umbrella
Helm chart and applying the supporting Kubernetes manifests with Kustomize.

## Prerequisites

- A Kubernetes cluster (v1.24+)
- `kubectl` configured against the cluster
- `helm` v3.12+
- `kustomize` (or `kubectl` v1.27+ with built-in `kubectl kustomize`)

## 1. Create the namespace and supporting manifests

The `k8s/` tree holds first-party resources: the `monitoring` namespace, the
Prometheus `ServiceAccount`/RBAC, a bundled Grafana dashboard `ConfigMap`,
`NetworkPolicy` rules, and a blackbox-exporter `Deployment`.

```bash
# Preview the rendered manifests
kubectl kustomize k8s/overlays/dev

# Apply the dev overlay
kubectl apply -k k8s/overlays/dev
```

Use `k8s/overlays/prod` for production sizing (more blackbox-exporter replicas
and larger resource limits).

## 2. Create the Grafana admin secret

The chart reads Grafana admin credentials from an existing Secret rather than
storing them in plaintext values:

```bash
kubectl -n monitoring create secret generic grafana-admin \
  --from-literal=admin-user=admin \
  --from-literal=admin-password='<strong-password>'
```

## 3. Install the Helm chart

```bash
# Add the upstream chart repositories used as dependencies
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

# Resolve chart dependencies (Prometheus + Grafana subcharts)
helm dependency update charts/prometheus-grafana

# Install/upgrade using the dev values
helm upgrade --install prometheus-grafana charts/prometheus-grafana \
  --namespace monitoring --create-namespace \
  -f charts/prometheus-grafana/values-dev.yaml
```

For production:

```bash
helm upgrade --install prometheus-grafana charts/prometheus-grafana \
  --namespace monitoring --create-namespace \
  -f charts/prometheus-grafana/values-prod.yaml
```

The same steps are wrapped by the `Makefile`:

```bash
make install VALUES=charts/prometheus-grafana/values-prod.yaml
```

## 4. Verify

```bash
kubectl -n monitoring get pods

# Prometheus UI
kubectl -n monitoring port-forward svc/prometheus-grafana-prometheus-server 9090:80

# Grafana UI
kubectl -n monitoring port-forward svc/prometheus-grafana-grafana 3000:80
```

## 5. Load alerting rules

The PrometheusRule definitions under `prometheus/rules/` follow the
`monitoring.coreos.com/v1` `PrometheusRule` CRD format. Apply them when running
the Prometheus Operator:

```bash
kubectl apply -n monitoring -f prometheus/rules/
```

## Uninstall

```bash
helm uninstall prometheus-grafana --namespace monitoring
kubectl delete -k k8s/overlays/dev
```
