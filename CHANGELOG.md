# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-07-08

### Added

- Umbrella Helm chart `charts/prometheus-grafana` with Prometheus and Grafana
  subchart dependencies, base values, and dev/prod overrides.
- First-party chart templates: `_helpers.tpl`, `NOTES.txt`, and an
  extra-scrape ConfigMap.
- `PrometheusRule` CRD alerting/recording rules for Kubernetes apps, nodes, and
  API SLOs under `prometheus/rules/`.
- Three importable Grafana dashboards (cluster overview, node exporter, API SLO)
  under `grafana/dashboards/`.
- Kustomize base and dev/prod overlays under `k8s/` (namespace, Prometheus RBAC,
  NetworkPolicy, bundled Grafana dashboard ConfigMap, blackbox-exporter).
- Installation and dashboards documentation under `docs/`.
- Manifest-oriented `Makefile` (lint, validate, template, install, clean).
- CI workflow (YAML lint, Helm lint/template, kubeconform), pre-commit hooks,
  issue/PR templates, CODEOWNERS, and Dependabot.
- Open-source project files: LICENSE (MIT), CONTRIBUTING, SECURITY, and
  CODE_OF_CONDUCT.
