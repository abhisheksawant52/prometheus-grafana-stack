.DEFAULT_GOAL := help
.PHONY: help lint validate template install clean

CHART      ?= charts/prometheus-grafana
RELEASE    ?= prometheus-grafana
NAMESPACE  ?= monitoring
VALUES     ?= $(CHART)/values-dev.yaml

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-12s\033[0m %s\n", $$1, $$2}'

lint: ## Lint YAML and the Helm chart
	yamllint -d relaxed .
	helm lint $(CHART)

validate: ## Render templates and manifests to validate them (no cluster needed)
	helm template $(RELEASE) $(CHART) -f $(VALUES) > /dev/null && echo "helm template OK"
	kubectl kustomize k8s/overlays/dev > /dev/null && echo "kustomize dev OK"
	kubectl kustomize k8s/overlays/prod > /dev/null && echo "kustomize prod OK"

template: ## Render the Helm chart with dev values to stdout
	helm template $(RELEASE) $(CHART) -f $(VALUES)

install: ## Install/upgrade the stack via Helm into $(NAMESPACE)
	helm dependency update $(CHART)
	helm upgrade --install $(RELEASE) $(CHART) \
		--namespace $(NAMESPACE) --create-namespace \
		-f $(VALUES)

clean: ## Remove rendered output and chart dependency artifacts
	rm -rf $(CHART)/charts $(CHART)/Chart.lock
	find . -type f -name '*.rendered.yaml' -delete
