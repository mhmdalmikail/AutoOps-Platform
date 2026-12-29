SHELL := /bin/bash
.DEFAULT_GOAL := help

CLUSTER   ?= autoops
TF_DIR    := infra/terraform
APP_DIR   := apps/demo-api
IMAGE     := autoops/demo-api:dev

.PHONY: help
help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

.PHONY: check-tools
check-tools: ## Verify required CLIs are installed
	@for t in docker kind kubectl terraform; do \
	  command -v $$t >/dev/null || { echo "Missing: $$t (see README > Prerequisites)"; exit 1; }; \
	done
	@docker info >/dev/null 2>&1 || { echo "Docker is not running"; exit 1; }
	@echo "All tools found."

.PHONY: up
up: check-tools ## Create the cluster, install ArgoCD and deploy everything
	terraform -chdir=$(TF_DIR) init -upgrade
	terraform -chdir=$(TF_DIR) apply -auto-approve
	kind export kubeconfig --name $(CLUSTER)
	$(MAKE) image
	@echo ""
	@echo "Platform is up. ArgoCD is syncing apps from Git."
	@echo "  Demo API:  curl http://localhost:8080/"
	@echo "  ArgoCD:    make argocd-ui"

.PHONY: down
down: ## Destroy the cluster and everything in it
	terraform -chdir=$(TF_DIR) destroy -auto-approve

.PHONY: image
image: ## Build the demo-api image and load it into the cluster
	docker build -t $(IMAGE) $(APP_DIR)
	kind load docker-image $(IMAGE) --name $(CLUSTER)
	-kubectl -n demo rollout restart deployment/demo-api 2>/dev/null

.PHONY: status
status: ## Show ArgoCD apps and demo pods
	kubectl -n argocd get applications
	kubectl -n demo get pods -o wide

.PHONY: argocd-ui
argocd-ui: ## Open the ArgoCD UI on http://localhost:8443
	kubectl -n argocd port-forward svc/argocd-server 8443:80

.PHONY: argocd-password
argocd-password: ## Print the initial ArgoCD admin password
	@kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo

.PHONY: test
test: ## Run the demo-api unit tests
	cd $(APP_DIR) && python -m pytest -q

.PHONY: lint
lint: ## Lint Python and Terraform
	cd $(APP_DIR) && ruff check . && ruff format --check .
	terraform -chdir=$(TF_DIR) fmt -check -recursive
