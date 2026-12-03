
# Exercise 7 — Automated Kubernetes Deployment with Ansible

## 1. Project Overview

This project demonstrates automated deployment of a Java Spring Boot
application and a MySQL database to Kubernetes using Ansible, Helm,
and Makefile.

The main objective is to provide a reproducible deployment workflow
that allows developers to deploy the application without manually
creating Kubernetes resources or applying Kubernetes manifests.

### Key Features

- Automated Kubernetes application deployment with Ansible
- Container image distribution through Docker Hub
- Persistent MySQL database storage
- Automatic database initialization
- Kubernetes service discovery
- Configuration management using ConfigMaps
- Secrets management using Ansible Vault and Kubernetes Secrets
- Helm-based NGINX Ingress Controller installation
- Browser and REST API access
- Makefile-based developer workflow
- Support for multiple independent Minikube clusters
- Verified clean deployment and Ansible idempotency

## 2. Architecture

```text
Developer
    |
 Makefile
    |
 Ansible
    |
 Kubernetes API
    |
 Application Resources
```

Application traffic flow:

```text
Browser / REST API Client
    |
 http://127.0.0.1
    |
 Minikube Tunnel
    |
 NGINX LoadBalancer Service
    |
 NGINX Ingress Controller
    |
 Java Ingress
    |
 Java Service (8080)
    |
 Java Pod
    |
 MySQL Service (3306)
    |
 MySQL Pod (1 replica)
    |
 Persistent Volume Claim (1 GiB)
```

## 3. Technologies

| Technology | Purpose |
|------------|---------|
| Java 21 | Application runtime |
| Spring Boot | Application framework |
| MySQL 8.4 | Relational database |
| Docker | Container image creation |
| Docker Hub | Container registry |
| Kubernetes | Container orchestration |
| Minikube | Local Kubernetes infrastructure |
| Ansible | Deployment automation |
| Ansible Vault | Encrypted secrets management |
| Helm | Kubernetes package management |
| NGINX Ingress | HTTP traffic routing |
| Makefile | Developer command interface |

## 4. Project Structure

```text
ansible/
├── Dockerfile
├── .dockerignore
├── .gitignore
├── Makefile
├── src/
├── terraform/
├── ansible/
└── k8s/
    ├── README.md
    ├── deploy.yaml
    ├── requirements.yaml
    ├── requirements.txt
    ├── manifests/
    │   ├── mysql-pvc.yaml
    │   ├── mysql-configmap.yaml
    │   ├── mysql-deployment.yaml
    │   ├── mysql-service.yaml
    │   ├── java-configmap.yaml
    │   ├── java-deployment.yaml
    │   ├── java-service.yaml
    │   └── java-ingress.yaml
    ├── vars/
    │   └── secrets.yaml
    └── .venv/
```

The encrypted secrets file and Python virtual environment are
excluded from Git and must be prepared locally.

## 5. Prerequisites

Install the following tools before deploying the application:

- Docker Desktop
- Minikube
- Ansible
- Python 3 with virtual environment support
- Helm
- GNU Make
- kubectl

Start Docker Desktop before creating a Kubernetes cluster.

Java 21 and Gradle are required only when rebuilding the application
image from source.

### Tested Environment

| Component | Tested version |
|-----------|----------------|
| Operating system | macOS, ARM64 |
| Minikube | 1.38.0 |
| Kubernetes | 1.35.0 |
| Docker | 29.2.0 |
| Ansible | 14.0.0 |
| kubernetes.core | 6.4.0 |
| Python Kubernetes client | 35.0.0 |
| Helm | 4.1.1 |
| ingress-nginx Helm chart | 4.14.3 |
| GNU Make | 3.81 |

The local kubectl version should be compatible with the Kubernetes
cluster version. Minikube can provide a matching kubectl version.

## 6. Quick Start

Run all Makefile commands from the repository root.

### Step 1 — Install Dependencies

```bash
make setup
```

This command:

- Installs the required Ansible collection.
- Creates a Python virtual environment if necessary.
- Installs Python dependencies.

### Step 2 — Start Kubernetes

```bash
make cluster
```

This command starts the default Minikube cluster using the Docker
driver and verifies its status.

### Step 3 — Configure Secrets

```bash
make secrets
```

If the encrypted secrets file does not exist, Ansible Vault prompts
the developer to create it.

Add the following variables using secure password values:

```yaml
mysql_root_password: "CHANGE_ME"
mysql_user: "javaapp"
mysql_password: "CHANGE_ME"
mysql_database: "java_app_db"
```

Save and close the editor.

If the secrets file already exists, the Makefile skips its creation.

### Step 4 — Deploy the Application

```bash
make deploy
```

Enter the Ansible Vault password when prompted.

The Makefile verifies the active Kubernetes context before executing
the Ansible playbook.

### Step 5 — Start the Tunnel

Open a separate terminal and run:

```bash
make tunnel
```

Keep this terminal open while accessing the application.

On macOS, administrator privileges may be required to expose
ports 80 and 443.

### Step 6 — Test the Application

From another terminal:

```bash
make test
```

Expected response for a newly initialized database:

```json
[
  {"name":"Alex","role":"Developer"},
  {"name":"Anna","role":"QA Engineer"},
  {"name":"Julia","role":"Developer"}
]
```

Open the application in a browser:

http://127.0.0.1

### Step 7 — Verify Kubernetes Resources

```bash
make status
```

## 7. Makefile Reference

| Command | Description |
|---------|-------------|
| make help | Display available commands and configuration |
| make setup | Install Ansible and Python dependencies |
| make cluster | Start the Minikube cluster |
| make secrets | Create encrypted secrets if missing |
| make deploy | Deploy the application using Ansible |
| make tunnel | Expose the application locally |
| make test | Execute an HTTP GET API smoke test |
| make status | Display Kubernetes resource status |

Running `make` without arguments displays the help menu.

## 8. Multiple Kubernetes Environments

The Makefile supports a configurable Minikube profile.

```makefile
PROFILE ?= minikube
```

The default profile is `minikube`.

A custom profile can be used to create an independent Kubernetes
cluster for development, testing, or experimentation.

### Create a Clean Test Environment

Stop the existing tunnel using Ctrl+C.

Optionally stop the original cluster to release local resources:

```bash
minikube stop -p minikube
```

Create a separate cluster:

```bash
make cluster PROFILE=exercise7-test
```

Deploy the application:

```bash
make deploy PROFILE=exercise7-test
```

Verify the resources:

```bash
make status PROFILE=exercise7-test
```

Start the tunnel in a separate terminal:

```bash
make tunnel PROFILE=exercise7-test
```

Test the application:

```bash
make test
```

List available clusters:

```bash
minikube profile list
```

Each profile has independent Kubernetes resources and persistent
storage.

The current implementation shares the local Ansible Vault file
between profiles. It does not provide environment-specific secrets.

Only one tunnel should be active at a time because the application
uses the same local HTTP address.

The API test targets the local HTTP endpoint rather than a specific
Kubernetes context.

### Deployment Safety

The Makefile checks that the current Kubernetes context matches
the requested profile before deployment.

It also passes the selected context to Kubernetes and Helm through
environment variables.

A context mismatch causes the deployment command to terminate.

## 9. Docker Image

The application image is hosted on Docker Hub:

```text
davjulia/java-app:1.0
```

The existing image was built for ARM64.

Rebuilding the image is not required for normal deployment on the
tested environment.

To rebuild and publish the image using Java 21 and an authorized
Docker Hub account:

```bash
./gradlew build
docker build -t davjulia/java-app:1.0 .
docker login
docker push davjulia/java-app:1.0
```

An AMD64 or multi-platform image is required when deploying to
incompatible worker node architectures.

## 10. Ansible Deployment Workflow

The Ansible playbook performs the following tasks:

1. Create the application namespace.
2. Create the MySQL Kubernetes Secret.
3. Create the MySQL Persistent Volume Claim.
4. Create the MySQL ConfigMap.
5. Create the MySQL Deployment.
6. Create the MySQL Service.
7. Create the Java ConfigMap.
8. Create the Java Deployment.
9. Create the Java Service.
10. Configure the NGINX Helm repository.
11. Install the NGINX Ingress Controller.
12. Create the Java Ingress.

Ansible waits for the MySQL and Java Deployments to become ready.

### Kubernetes Resources

| Resource | Name |
|----------|------|
| Application Namespace | java-mysql-app |
| MySQL Secret | mysql-secret |
| MySQL PVC | mysql-pvc |
| MySQL ConfigMap | mysql-init-config |
| MySQL Deployment | mysql |
| MySQL Service | mysql |
| Java ConfigMap | java-app-config |
| Java Deployment | java-app |
| Java Service | java-app |
| Java Ingress | java-app-ingress |
| Ingress Namespace | ingress-nginx |

## 11. Manual Deployment

The Makefile is the recommended deployment interface.

The following commands provide an alternative workflow for
troubleshooting or understanding the underlying automation.

### Start Kubernetes

```bash
minikube start --driver=docker
```

### Install Dependencies

```bash
ansible-galaxy collection install -r k8s/requirements.yaml
python3 -m venv k8s/.venv
k8s/.venv/bin/pip install -r k8s/requirements.txt
```

### Configure Ansible Vault

If the encrypted secrets file does not already exist:

```bash
mkdir -p k8s/vars
ansible-vault create k8s/vars/secrets.yaml
```

Use the variables described in the Quick Start section.

### Verify Kubernetes Context

```bash
kubectl config current-context
```

Confirm that the displayed context is the intended deployment target.

### Execute Ansible

For the default Minikube cluster:

```bash
K8S_AUTH_CONTEXT=minikube HELM_KUBECONTEXT=minikube \
ansible-playbook -i localhost, k8s/deploy.yaml \
  -e "ansible_python_interpreter=$PWD/k8s/.venv/bin/python" \
  --ask-vault-pass
```

### Expose the Application

In a separate terminal:

```bash
minikube tunnel -p minikube
```

## 12. Secrets Management

Sensitive database credentials are stored in an encrypted Ansible
Vault file:

```text
k8s/vars/secrets.yaml
```

The file is excluded from Git.

Ansible reads the encrypted variables and creates a Kubernetes Secret.

The Java and MySQL containers receive credentials through
environment variables.

Sensitive Ansible task output is suppressed using `no_log: true`.

To edit existing secrets:

```bash
ansible-vault edit k8s/vars/secrets.yaml
```

Changing the Vault file does not automatically rotate credentials
inside an already initialized MySQL database.

Kubernetes Secrets are not inherently encrypted at rest by default.
Additional security controls are required for production environments.

## 13. Database Initialization and Persistence

MySQL runs as a single-replica Deployment.

The database uses a 1 GiB Persistent Volume Claim with:

- StorageClass: standard
- Access mode: ReadWriteOnce
- Mount path: /var/lib/mysql
- Deployment strategy: Recreate

The initialization ConfigMap contains SQL statements that create the
team_members table and insert three initial records.

Initialization scripts run only when the MySQL data directory is empty.

Data persistence was verified in the original Minikube cluster by
deleting the MySQL Pod and allowing Kubernetes to recreate it.

All database records, including the updated role, were preserved.

The Java Deployment required a restart to restore its JDBC connection
after MySQL Pod replacement.

## 14. API Testing

### Retrieve Team Members

```bash
curl -sS http://127.0.0.1/get-data
```

### Update a Team Member

```bash
curl -i -X POST http://127.0.0.1/update-roles \
  -H "Content-Type: application/json" \
  -d '[{"name":"Julia","role":"DevOps Engineer"}]'
```

Retrieve the records again to verify the update.

The POST request modifies the database in the environment currently
exposed by the active tunnel.

The Makefile smoke test checks HTTP connectivity but does not
automatically validate the JSON response or database contents.

## 15. Testing and Validation

### Clean Deployment Test

A new independent Minikube cluster was created using:

```bash
make cluster PROFILE=exercise7-test
```

The application was deployed without manually applying Kubernetes
manifests or executing SQL initialization commands.

First deployment result:

```text
ok=12 changed=11 unreachable=0 failed=0
```

The Helm repository task reported no changes because the repository
was already configured on the local machine.

### Idempotency Test

The same deployment was executed again without configuration changes.

```text
ok=12 changed=0 unreachable=0 failed=0
```

All Pods retained their existing names and reported zero restarts.

The Persistent Volume Claim remained Bound.

The API continued returning the expected initial database records.

### Validation Summary

| Test | Result |
|------|--------|
| Makefile command execution | PASSED |
| Multiple Minikube profiles | PASSED |
| Clean Kubernetes cluster creation | PASSED |
| Automated Ansible deployment | PASSED |
| Docker image retrieval | PASSED |
| Automatic MySQL initialization | PASSED |
| Initial database records | PASSED |
| Persistent Volume provisioning | PASSED |
| MySQL persistence after Pod replacement | PASSED |
| NGINX installation through Helm | PASSED |
| Ingress connectivity | PASSED |
| Browser access | PASSED |
| GET API | PASSED |
| POST API update in original cluster | PASSED |
| Ansible reported idempotency | PASSED |
| API availability after redeployment | PASSED |
| Stable Pods after redeployment | PASSED |

The clean deployment and idempotency tests were completed on
December 3, 2026.

The clean deployment test used existing local tools, dependencies,
Docker credentials, and Ansible Vault configuration.

A completely fresh developer workstation setup has not been tested.

## 16. Troubleshooting

### Kubernetes Context Mismatch

Check the active context:

```bash
kubectl config current-context
```

Switch to the intended context if necessary:

```bash
kubectl config use-context exercise7-test
```

Then repeat the deployment with the matching PROFILE.

### LoadBalancer External IP Is Pending

Start the tunnel for the intended cluster:

```bash
make tunnel PROFILE=exercise7-test
```

Keep the terminal open.

### Application Is Not Accessible

Check the Kubernetes resources:

```bash
make status PROFILE=exercise7-test
```

Check Java logs:

```bash
minikube -p exercise7-test kubectl -- \
  logs deployment/java-app -n java-mysql-app
```

Check MySQL logs:

```bash
minikube -p exercise7-test kubectl -- \
  logs deployment/mysql -n java-mysql-app
```

### Database Connection Lost After MySQL Restart

The current Java application uses a single JDBC connection.

Restart the Java Deployment:

```bash
minikube -p exercise7-test kubectl -- \
  rollout restart deployment/java-app -n java-mysql-app
```

Wait for the Deployment to become ready:

```bash
minikube -p exercise7-test kubectl -- \
  rollout status deployment/java-app -n java-mysql-app
```

### Helm Idempotency Warning

Ansible may report that its default Helm idempotency check can
miss changes in certain cases.

The helm-diff plugin version 3.4.1 or later is recommended by
the Ansible module for improved change detection.

The plugin is not currently installed as part of this project.

### kubectl Version Mismatch

Use the Minikube-managed kubectl version:

```bash
minikube -p exercise7-test kubectl -- get pods -A
```

## 17. Known Limitations

- Java uses a single JDBC connection and does not automatically
  reconnect after MySQL Pod replacement.
- Java Deployment restart is required to restore the lost connection.
- The readiness probe does not reliably detect database failures.
- SQL error handling and parameterized queries require improvement.
- Browser-based role editing has not been successfully verified.
- A frontend profile image does not load.
- The Helm idempotency check has known limitations.
- The API smoke test does not validate JSON content.
- Multiple profiles currently share the same local Vault file.
- The published Java image was built for ARM64.
- A fresh developer workstation setup has not been tested.
- The community ingress-nginx controller is no longer maintained
  and is used only for educational purposes.
- The application uses local HTTP rather than production HTTPS.
- The current implementation is not production-ready.

## 18. Environment Cleanup

Stop the active tunnel by pressing Ctrl+C in its terminal.

### Stop a Cluster Without Deleting Data

```bash
minikube stop -p exercise7-test
```

### Restart the Original Cluster

```bash
make cluster PROFILE=minikube
```

Start its tunnel:

```bash
make tunnel PROFILE=minikube
```

### Permanently Delete the Test Cluster

WARNING: The following command permanently removes the test
cluster and its local persistent database data.

```bash
minikube delete -p exercise7-test
```

Verify the remaining clusters:

```bash
minikube profile list
```

## 19. Future Improvements

- Implement JDBC connection pooling using HikariCP.
- Improve readiness and liveness probes.
- Use parameterized SQL queries.
- Improve API error handling.
- Implement automated API response validation.
- Support environment-specific configuration and secrets.
- Publish multi-platform Docker images.
- Replace the retired ingress-nginx controller with a maintained
  ingress or Gateway API implementation.
- Implement CI/CD using GitHub Actions.
- Provision AWS EKS infrastructure using Terraform.
- Support Amazon EBS persistent storage.
- Evaluate Amazon ECR and Amazon RDS.
- Implement monitoring using Prometheus and Grafana.
- Configure production DNS, TLS, and HTTPS.

## 20. Conclusion

This project demonstrates automated Kubernetes application deployment,
container image distribution, service discovery, persistent storage,
configuration management, secrets management, and ingress routing.

The Makefile provides a simplified developer interface, while Ansible
manages Kubernetes application resources and Helm installations.

Clean deployment, automatic database initialization, browser access,
API connectivity, and reported Ansible idempotency have been
successfully verified.

Developers can deploy the application after completing the initial
environment setup without manually applying Kubernetes manifests.
