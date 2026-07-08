# Dashboards

The stack ships three ready-to-import Grafana dashboards under
`grafana/dashboards/`. All of them target a Prometheus data source named
`Prometheus` (the default provisioned by the chart) and expose template
variables so a single dashboard works across namespaces, nodes, or jobs.

| File                    | UID                | Purpose                                                        | Variables    |
| ----------------------- | ------------------ | -------------------------------------------------------------- | ------------ |
| `cluster-overview.json` | `cluster-overview` | Running pods, CPU and memory usage aggregated by namespace.    | `namespace`  |
| `node-exporter.json`    | `node-exporter`    | Per-node CPU utilization, available memory, and root disk use. | `instance`   |
| `api-slo.json`          | `api-slo`          | Availability, 5xx error ratio, and p99 latency SLO tracking.   | `job`        |

## Importing manually

1. In Grafana, go to **Dashboards → New → Import**.
2. Upload the JSON file or paste its contents.
3. Select the `Prometheus` data source when prompted.

## Provisioning automatically

The Grafana Helm subchart runs a sidecar that watches ConfigMaps labelled
`grafana_dashboard: "1"`. The base manifest
`k8s/base/grafana-configmap-dashboards.yaml` demonstrates this pattern with a
bundled starter dashboard. To provision the full dashboards, create a ConfigMap
from the JSON files:

```bash
kubectl -n monitoring create configmap grafana-dashboards-full \
  --from-file=grafana/dashboards/ \
  --dry-run=client -o yaml | kubectl label -f - --local -o yaml \
  grafana_dashboard=1 | kubectl apply -f -
```

## SLO dashboard metrics

`api-slo.json` relies on the recording rules defined in
`prometheus/rules/slo.rules.yml`:

- `job:request_errors:ratio_rate5m` — 5xx error ratio over 5 minutes.
- `job:request_latency_seconds:p99_5m` — p99 request latency over 5 minutes.

These assume your application exposes `http_requests_total` and
`http_request_duration_seconds_bucket` metrics.
