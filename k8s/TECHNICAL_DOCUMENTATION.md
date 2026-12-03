# Technical Documentation — Exercise 7

## 1. Purpose and scope

This project automates deployment of a Java Spring Boot application and MySQL to local Kubernetes using Ansible, Helm and GNU Make. The implementation is intended for learning and reproducible local deployments, not production operation. AWS EKS is a future extension, not an implemented environment.

## 2. System architecture

```mermaid
flowchart TD
    Browser --> Tunnel[Minikube tunnel]
    Tunnel --> LB[NGINX LoadBalancer Service]
    LB --> Controller[NGINX Ingress Controller]
    Ingress[Java Ingress routing rules] -. configures .-> Controller
    Controller --> JS[Java Service :8080]
    JS --> JP[Java Pod]
    JP --> MS[MySQL Service :3306]
    MS --> MP[MySQL Pod]
    MP --> PVC[MySQL PVC: 1 GiB]
    CM[Java ConfigMap] -. configuration .-> JP
    Secret[MySQL Secret] -. credentials .-> JP
    Secret -. credentials .-> MP
    SQL[MySQL initialization ConfigMap] -. initialization .-> MP
```

The Java and MySQL workloads reside in namespace `java-mysql-app`. The ingress controller resides in `ingress-nginx`. Internal Services use ClusterIP; the ingress controller exposes a LoadBalancer Service. The tunnel provides local HTTP access at `http://127.0.0.1`.

## 3. Technology decisions

| Technology | Role and rationale |
|---|---|
| Docker | Packages the Java runtime and application JAR into a deployable image. |
| Docker Hub | Distributes the image independently of the developer workstation. |
| Minikube | Provides isolated local Kubernetes clusters without cloud infrastructure charges. |
| Kubernetes | Manages workload lifecycle, service discovery and persistent storage. |
| Ansible | Applies declarative resource definitions and coordinates deployment tasks. |
| Helm | Installs the ingress controller as a packaged release. |
| Make | Provides a consistent developer-facing command interface. |
| Ansible Vault | Encrypts local database credentials at rest. |

## 4. Container image

The Dockerfile uses `eclipse-temurin:21-jre`, sets `/app` as its working directory, copies `build/libs/java-app-1.0-SNAPSHOT.jar` to `app.jar`, exposes port 8080 and starts `java -jar app.jar`.

The deployed image is `davjulia/java-app:1.0`, built for ARM64. The Java Deployment uses `imagePullPolicy: Always`. The tag is mutable; a digest-pinned or immutable versioning strategy would improve reproducibility. AMD64 workers require a compatible image build. The current build requires a prebuilt JAR; it is not a multi-stage Docker build.

## 5. Kubernetes resource design

| Resource | Name | Responsibility |
|---|---|---|
| Namespace | java-mysql-app | Application resource grouping |
| Secret | mysql-secret | Database credentials and database name |
| ConfigMap | mysql-init-config | SQL initialization script |
| PVC | mysql-pvc | Persistent database storage |
| Deployment | mysql | Single MySQL 8.4 replica |
| Service | mysql | Stable internal endpoint on port 3306 |
| ConfigMap | java-app-config | Java database host and name |
| Deployment | java-app | Single Java replica |
| Service | java-app | Stable internal endpoint on port 8080 |
| Ingress | java-app-ingress | Hostless prefix routing for `/` |
| Helm release | ingress-nginx | Ingress controller and external Service |

The Java application connects to MySQL using the Service DNS name `mysql`, rather than a Pod IP. Both application Services are internal. The Ingress uses class `nginx` and routes requests to `java-app:8080`.

### Workload readiness

MySQL uses a TCP readiness probe on port 3306. Java uses an HTTP readiness probe against `/get-data` on port 8080. The Ansible deployment tasks wait up to 300 seconds for each Deployment. TCP readiness does not guarantee successful SQL operations, and the Java endpoint can return HTTP success even when SQL fails. These checks are therefore not complete database health guarantees.

## 6. Database lifecycle

MySQL uses a single replica with the Recreate deployment strategy and a 1 GiB ReadWriteOnce PVC backed by the Minikube `standard` StorageClass. The volume is mounted at `/var/lib/mysql`. The initialization ConfigMap is mounted at `/docker-entrypoint-initdb.d`.

On an empty data directory, MySQL initializes the database and executes the SQL script, creating `team_members` with `member_name` as its primary key and `member_role` as its role column. The script inserts Alex (Developer), Anna (QA Engineer) and Julia (Developer) using `INSERT IGNORE`.

Initialization does not run again on an existing initialized data directory. Changing the ConfigMap is not a database migration mechanism. The PVC preserves data across Pod replacement, but does not provide backups, high availability or protection from cluster deletion.

## 7. Configuration and secrets

The Java ConfigMap provides `DB_SERVER=mysql` and `DB_NAME=java_app_db`. The Java Deployment obtains `DB_USER` and `DB_PASSWORD` from the MySQL Secret. MySQL receives `MYSQL_ROOT_PASSWORD`, `MYSQL_USER`, `MYSQL_PASSWORD` and `MYSQL_DATABASE` through the Secret.

The local encrypted file `k8s/vars/secrets.yaml` is loaded by Ansible. Secret creation uses `no_log: true`. The Vault file and `k8s/.venv/` are excluded from Git. Kubernetes Secrets are not automatically equivalent to encrypted storage; production requires appropriate encryption, access control and rotation. Editing Vault credentials does not rotate existing MySQL accounts automatically. The configured database name must remain consistent with the Java ConfigMap.

## 8. Deployment orchestration

The playbook `k8s/deploy.yaml` runs on localhost with a local connection and uses `kubernetes.core` modules. Dependencies are declared in `k8s/requirements.yaml` and `k8s/requirements.txt` (collection 6.4.0 and Kubernetes Python client 35.0.0).

The twelve tasks execute in this order:

1. Create namespace.
2. Create MySQL Secret.
3. Create PVC.
4. Create MySQL initialization ConfigMap.
5. Create MySQL Deployment and wait for readiness.
6. Create MySQL Service.
7. Create Java ConfigMap.
8. Create Java Deployment and wait for readiness.
9. Create Java Service.
10. Configure ingress-nginx Helm repository.
11. Install ingress-nginx chart version 4.14.3 and wait for readiness.
12. Create Java Ingress.

The Helm controller uses one replica and a LoadBalancer Service. The deployment uses desired-state operations rather than manual `kubectl apply` commands. It is not transactional: a failed run may leave partially created resources, which can be inspected before retrying.

## 9. Developer interface and isolation

The root Makefile exposes `help`, `setup`, `cluster`, `secrets`, `deploy`, `tunnel`, `test` and `status`. The `PROFILE` variable defaults to `minikube`. The cluster, deploy, tunnel and status targets support custom profiles.

The deploy target checks the active kubeconfig context against the requested profile and passes `K8S_AUTH_CONTEXT` and `HELM_KUBECONTEXT` to the playbook process. The context guard prevents accidental deployment when the active context does not match the requested profile. The status target uses Minikube-managed kubectl. The test target sends an HTTP request to localhost, not directly to a selected Kubernetes context; only one tunnel should be active at a time.

Separate Minikube profiles isolate Kubernetes resources and local volumes. They currently share the same local Vault file and dependency installation. They are not independent security environments. See `README.md` for operational commands.

## 10. Validation evidence

Testing used macOS ARM64, Minikube 1.38.0, Kubernetes 1.35.0, Docker 29.2.0, Ansible 14.0.0 and Helm 4.1.1.

| Test | Observed result |
|---|---|
| Clean cluster `exercise7-test` | Running; original `minikube` stopped, not deleted |
| First clean deployment | ok=12, changed=11, failed=0 |
| Initial database records | All three expected records returned by GET API without manual SQL |
| Workload readiness | Java, MySQL and ingress controller each 1/1 Ready |
| Storage | PVC Bound, 1 GiB, standard, RWO |
| Browser and API | Accessible through localhost tunnel |
| Repeated deployment | ok=12, changed=0, failed=0 |
| Post-redeployment verification | Same Pod names and volume identifier; zero restarts; unchanged API records |
| Original cluster POST API | Julia role updated to DevOps Engineer and verified by GET |
| Original cluster persistence | Updated data preserved after MySQL Pod replacement |
| Original cluster recovery | Java restart required to restore JDBC connection |

Clean deployment and final verification were completed by December 3, 2026. The test reused existing workstation tools, Python dependencies, Helm repository configuration and Vault credentials. A completely fresh workstation bootstrap was not tested. The Helm module warned that its default idempotency check can miss changes; `helm-diff` was not installed. The observed zero-change result is evidence for this tested configuration, not a universal guarantee.

## 11. Failure modes and operational limitations

| Failure mode | Impact / mitigation |
|---|---|
| Wrong kubeconfig context | Deployment guard exits; select the intended context. |
| Tunnel absent | Local endpoint unavailable; start the correct profile tunnel. |
| MySQL Pod replacement | Single JDBC connection becomes stale; restart Java as a temporary recovery measure. |
| SQL failure | API can return HTTP success despite failure; inspect logs and verify response content. |
| Incompatible image architecture | Publish a compatible or multi-platform image. |
| Cluster deletion | Local persistent data can be lost; back up required data first. |
| kubectl version mismatch | Use Minikube-managed kubectl for diagnostics. |

The frontend profile image does not load, and browser-based role editing has not been successfully verified. The smoke test checks HTTP success rather than JSON correctness. The community ingress-nginx controller is retired and is used here for educational purposes only. The system uses local HTTP, a single database replica, no automated backup process and no production-grade security or monitoring configuration.

## 12. Future architecture: AWS EKS

A cloud extension would separate infrastructure provisioning from application deployment. Terraform could provision VPC networking, EKS, worker nodes and IAM access. Ansible could continue managing application resources, with environment-specific configuration for storage, secrets and ingress. EBS CSI storage or RDS, ECR, a maintained ingress or Gateway API implementation, and TLS would need evaluation. Minikube profiles, Kubernetes contexts and AWS credential profiles are distinct concepts; the current Makefile is Minikube-specific. No AWS resources are provisioned by this exercise.

## 13. Engineering improvement priorities

1. Replace the single JDBC connection with connection pooling and robust recovery.
2. Use parameterized SQL and return meaningful HTTP error statuses.
3. Improve health probes and automate semantic API tests.
4. Separate environment credentials and configuration; introduce backups.
5. Publish immutable multi-platform images and replace the retired ingress controller.
6. Add CI/CD, observability and cloud infrastructure automation.

## 14. Conclusion

The exercise demonstrates repeatable local Kubernetes deployment with a developer-friendly Makefile, Ansible resource management, Helm packaging, persistent database storage and ingress routing. Clean deployment and reported idempotency were verified. The documented limitations define the boundary between the educational implementation and a production-ready service.
