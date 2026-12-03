
.DEFAULT_GOAL := help

PROFILE ?= minikube

.PHONY: help setup cluster secrets deploy tunnel test status


help:
	@echo "Java MySQL Kubernetes Deployment"
	@echo ""
	@echo "Available commands:"
	@echo "  make setup    - Install dependencies"
	@echo "  make cluster  - Start Minikube cluster"
	@echo "  make secrets  - Configure Ansible Vault"
	@echo "  make deploy   - Deploy application with Ansible"
	@echo "  make tunnel   - Start Minikube tunnel"
	@echo "  make test     - Test application API"
	@echo "  make status   - Show Kubernetes resources"
	@echo ""
	@echo "Configuration:"
	@echo "  PROFILE       - Minikube profile (default: minikube)"
	@echo "  Active target profile: $(PROFILE)"
	@echo ""
	@echo "Default deployment:"
	@echo "  make setup"
	@echo "  make cluster"
	@echo "  make secrets"
	@echo "  make deploy"
	@echo "  make tunnel"
	@echo "  make test"
	@echo ""
	@echo "Custom profile example:"
	@echo "  make cluster PROFILE=exercise7-test"
	@echo "  make deploy PROFILE=exercise7-test"
	@echo "  make status PROFILE=exercise7-test"
	@echo "  make tunnel PROFILE=exercise7-test"
	@echo ""
	@echo "Run tunnel in a separate terminal."
	@echo "Use only one tunnel at a time."
	@echo "Application URL: http://127.0.0.1"

setup:
	@echo "Installing Ansible collections..."
	ansible-galaxy collection install -r k8s/requirements.yaml
	@echo "Preparing Python virtual environment..."
	@test -d k8s/.venv || python3 -m venv k8s/.venv
	@echo "Installing Python dependencies..."
	k8s/.venv/bin/pip install -r k8s/requirements.txt
	@echo "Environment setup completed successfully."

cluster:
	@echo "Starting Minikube cluster: $(PROFILE)..."
	minikube start -p "$(PROFILE)" --driver=docker
	@echo "Checking Minikube status..."
	minikube status -p "$(PROFILE)"
	@echo "Kubernetes cluster is ready."

secrets:
	@mkdir -p k8s/vars
	@if [ -f k8s/vars/secrets.yaml ]; then \
		echo "Ansible Vault already exists. Skipping creation."; \
	else \
		echo "Creating encrypted Ansible Vault..."; \
		ansible-vault create k8s/vars/secrets.yaml; \
	fi


deploy:
	@echo "Checking Kubernetes context..."
	@test "$$(kubectl config current-context)" = "$(PROFILE)" || \
		{ echo "Error: Expected $(PROFILE) context."; exit 1; }
	@echo "Deploying Java MySQL application to $(PROFILE)..."
	K8S_AUTH_CONTEXT="$(PROFILE)" HELM_KUBECONTEXT="$(PROFILE)" \
		ansible-playbook -i localhost, k8s/deploy.yaml \
		-e "ansible_python_interpreter=$(CURDIR)/k8s/.venv/bin/python" \
		--ask-vault-pass
	@echo "Deployment completed successfully."


tunnel:
	@echo "Starting Minikube tunnel for $(PROFILE)..."
	@echo "Application URL: http://127.0.0.1"
	@echo "Keep this terminal open. Press Ctrl+C to stop."
	minikube tunnel -p "$(PROFILE)"

test:
	@echo "Testing Java application API..."
	curl --fail --silent --show-error --max-time 15 http://127.0.0.1/get-data
	@echo ""
	@echo "API test completed successfully."


status:
	@echo "=== Minikube cluster: $(PROFILE) ==="
	minikube status -p "$(PROFILE)"
	@echo ""
	@echo "=== Application resources ==="
	minikube -p "$(PROFILE)" kubectl -- get deployments,pods,services,ingress,pvc -n java-mysql-app
	@echo ""
	@echo "=== NGINX Ingress Controller ==="
	minikube -p "$(PROFILE)" kubectl -- get pods,services -n ingress-nginx
