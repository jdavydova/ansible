# Exercise 7 — Kubernetes Deployment with Ansible

## Overview

This project demonstrates automated deployment of a Java Spring Boot application and a MySQL database to a Kubernetes cluster using Ansible. Application resources are managed by Ansible, while the NGINX Ingress Controller is installed using Helm.

## Architecture

```text
Browser
   |
NGINX Ingress Controller
   |
Java Ingress
   |
Java Service (8080)
   |
Java Deployment
   |
MySQL Service (3306)
   |
MySQL Deployment (1 replica)
   |
Persistent Volume Claim (1 GiB)
```

## Technologies

- Java 21 and Spring Boot
- MySQL 8.4
- Docker and Docker Hub
- Kubernetes and Minikube
- Ansible and Ansible Vault
- Helm
- NGINX Ingress Controller

## Prerequisites

- Docker Desktop
- Minikube
- Ansible
- Python 3 with virtual environment support
- Helm
- kubectl (optional for troubleshooting)

## 1. Start the Kubernetes Cluster

Start Docker Desktop and run:

```bash
minikube start --driver=docker
```

## 2. Prepare Ansible Dependencies

Run the following commands from the repository root:

```bash
ansible-galaxy collection install kubernetes.core
python3 -m venv k8s/.venv
k8s/.venv/bin/pip install -r k8s/requirements.txt```

## 3. Docker Image

The application image is available on Docker Hub:

```text
davjulia/java-app:1.0
```

To rebuild and publish the image using Java 21 and an authorized Docker Hub account:

```bash
./gradlew build
docker build -t davjulia/java-app:1.0 .
docker login
docker push davjulia/java-app:1.0
```

The existing image was built on an ARM64 machine.

## 4. Configure Ansible Vault

Create an encrypted secrets file:

```bash
mkdir -p k8s/vars
ansible-vault create k8s/vars/secrets.yaml
```

Add the following variables, replacing the password placeholders with secure values:

```yaml
mysql_root_password: "CHANGE_ME"
mysql_user: "javaapp"
mysql_password: "CHANGE_ME"
mysql_database: "java_app_db"
```

The secrets file is excluded from Git. Ansible uses these variables to create a Kubernetes Secret.

## 5. Deploy the Application

Start the Minikube tunnel in a separate terminal and keep it running:

```bash
minikube tunnel
```

From the repository root, execute:

```bash
ansible-playbook -i localhost, k8s/deploy.yaml \
  -e "ansible_python_interpreter=$PWD/k8s/.venv/bin/python" \
  --ask-vault-pass
```

The playbook automatically creates:

- Application namespace
- MySQL Secret
- Persistent Volume Claim
- MySQL ConfigMap, Deployment and Service
- Java ConfigMap, Deployment and Service
- NGINX Ingress Controller using Helm
- Java Ingress

Ansible waits for the MySQL and Java Deployments to become ready.

## 6. Access the Application

Open http://127.0.0.1 in a browser.

## 7. Test the API

Retrieve team members:

```bash
curl -sS http://127.0.0.1/get-data
```

Update a team member's role:

```bash
curl -X POST http://127.0.0.1/update-roles \
  -H "Content-Type: application/json" \
  -d '[{"name":"Julia","role":"DevOps Engineer"}]'
```

Retrieve the data again to verify the update.

## 8. Data Persistence

MySQL uses a 1 GiB Persistent Volume Claim mounted at `/var/lib/mysql`.

Data persistence was successfully verified by deleting the MySQL Pod, allowing Kubernetes to recreate it, and checking that all database records and updated roles were preserved.

The MySQL initialization ConfigMap contains SQL statements for table creation and initial test data. Initialization scripts are executed only when the MySQL data directory is empty.

## 9. Idempotency

The Ansible playbook was executed multiple times against the existing deployment.

The final execution reported:

```text
ok=12 changed=0 unreachable=0 failed=0
```

## 10. Known Limitations

- The Java application uses a single JDBC connection and does not automatically reconnect after MySQL Pod replacement.
- Restarting the Java Deployment restores the database connection.
- The Java readiness probe does not reliably detect database connection failures.
- SQL error handling and parameterized queries should be improved before production use.
- Helm reports a warning about the accuracy of its default idempotency check.
- A completely fresh deployment with the final configuration has not yet been tested.
- Browser-based role editing has not been verified successfully, and a frontend profile image is missing.
- The community ingress-nginx controller is used for educational purposes and is no longer maintained.
- The application is configured for local HTTP access, not production HTTPS.

## Conclusion

The project demonstrates automated Kubernetes application deployment using Ansible, container image distribution, service discovery, ingress routing, persistent storage and Kubernetes self-healing.

Developers can deploy the application using a single Ansible playbook after completing the initial environment setup, without manually applying Kubernetes manifests.
