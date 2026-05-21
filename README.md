# Terraform — MVP (GCP)

IaC for the full MVP staging stack on Google Cloud: VPC networking, Compute Engine (MySQL/Redis), Artifact Registry, Cloud Run (API + Frontend), GKE with Kubernetes workloads, Cloud Build CI/CD, Cloud Storage, and monitoring.

## Prerequisites

- [Terraform >= 1.3](https://developer.hashicorp.com/terraform/install)
- [Google Cloud SDK (`gcloud`)](https://cloud.google.com/sdk/docs/install)
- GCP project with billing enabled

## Authentication

### 1. Set active Google account and project

```bash
gcloud config set account YOUR_EMAIL@gmail.com
gcloud auth list                        # line with * = active account
gcloud config set project YOUR_PROJECT_ID
gcloud config get-value project
```

### 2. Application Default Credentials (ADC) for Terraform

`gcloud auth login` alone is **not enough** for Terraform. Terraform reads **ADC**, which is a separate credential:

```bash
gcloud auth application-default login
gcloud auth application-default set-quota-project "$(gcloud config get-value project)"
```

Pick the **same** Google account as step 1 when the browser opens.

> **Multiple accounts:** `gcloud` and Terraform can use different Google accounts. Align them to the same user or ensure both have access to the target project.

### Quick check: which identity is ADC using?

```bash
ACCESS_TOKEN="$(gcloud auth application-default print-access-token)"
curl -sS "https://www.googleapis.com/oauth2/v1/tokeninfo?access_token=${ACCESS_TOKEN}" | head -c 500
```

Compare the `email` field with the account shown in `gcloud auth list`.

## Getting started

### 1. Create remote state bucket (once)

```bash
export PROJECT_ID=$(gcloud config get-value project)
gsutil mb -l asia-southeast1 "gs://${PROJECT_ID}-tfstate" 2>/dev/null || true
gsutil versioning set on "gs://${PROJECT_ID}-tfstate"
```

### 2. Configure backend

```bash
cd terraform/environments/staging
cp backend.tf.example backend.tf
```

Edit `backend.tf` — set `bucket` to `YOUR_PROJECT_ID-tfstate`.

### 3. Configure variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` — `project_id` **must match** `gcloud config get-value project`. Do not commit this file (it is in `.gitignore`).

### 4. Apply

```bash
terraform init
terraform plan
terraform apply
```

### 5. After apply

Use the outputs to connect to your infrastructure:

| Output | Usage |
|--------|-------|
| `api_instance_external_ip` | VM public IP |
| `ssh_via_iap_hint` | SSH command via IAP tunnel |
| `api_cloud_run_url` / `fe_cloud_run_url` | Cloud Run service endpoints |
| `gke_connect_hint` | `gcloud container clusters get-credentials ...` command |
| `artifact_registry_repository_url_prefix` | Docker image push target |

For Cloud Build, set `_GCE_INSTANCE` to the `api_instance_name` output.

## Project structure

```
terraform/
  environments/
    staging/
      main.tf                  Module composition, IAM, API enablement
      variables.tf             All input variables with defaults
      outputs.tf               Stack outputs (IPs, URLs, hints)
      versions.tf              Provider version constraints
      backend.tf.example       GCS remote state template
      terraform.tfvars.example Variable values template
  modules/
    networking/                VPC, public/private subnets, Cloud Router, NAT, VPC Connector
    firewall/                  HTTP/HTTPS public, SSH via IAP, internal, VPC Connector rules
    artifact_registry/         Docker repository with cleanup policies (keep 2, expire 30d)
    compute_engine/            GCE VM (e2-small) with Docker, MySQL, Redis via startup script
    cloud_run/                 API + Frontend Cloud Run services, migration job
    cloud_build/               GitHub push-triggered CI/CD pipelines (API + FE)
    gke/                       GKE cluster, autoscaling node pool, dedicated subnet
    k8s_workload/              K8s Deployment (app + NGINX sidecar), worker, Service, Ingress
    storage/                   GCS buckets (configurable per-bucket settings)
    monitoring/                Email notification channel for Cloud Monitoring alerts
```

## Modules

### networking

VPC with custom subnets and managed NAT for outbound internet access.

| Resource | Description |
|----------|-------------|
| `google_compute_network` | Custom VPC (regional routing) |
| `google_compute_subnetwork` x2 | Public (`10.10.1.0/24`) and private (`10.10.2.0/24`) subnets |
| `google_compute_router` + NAT | Cloud Router with managed NAT (all subnets) |
| `google_vpc_access_connector` | Serverless VPC Connector for Cloud Run (optional) |

### firewall

Network access control rules applied to the VPC.

| Rule | Ports | Source | Target tags |
|------|-------|--------|-------------|
| Web public | 80, 443 | `0.0.0.0/0` | `http-server` |
| SSH via IAP | 22 | `35.235.240.0/20` | `iap-ssh` |
| VPC Connector → MySQL | 3306 | VPC Connector CIDR | `http-server` |
| VPC Connector → Redis | 6379 | VPC Connector CIDR | `http-server` |
| Internal | All TCP/UDP/ICMP | VPC subnets | All instances |

### artifact\_registry

Docker container registry with automatic cleanup.

- Keeps minimum **2** image versions
- Deletes images older than **30 days**

### compute\_engine

GCE VM that hosts MySQL, Redis, and acts as a Docker host.

- **Image:** Ubuntu 22.04 LTS
- **Startup script** installs: Docker, MySQL Server, Redis Server, Google Cloud CLI
- **Network tags:** `http-server`, `iap-ssh`
- **Service account** with scoped IAM roles (Artifact Registry, Cloud Build, Compute, Storage, etc.)

### cloud\_run

Serverless services for API and frontend, plus a migration job.

| Resource | Description |
|----------|-------------|
| API service | Cloud Run v2, VPC Connector (private egress), configurable scaling |
| Frontend service | Cloud Run v2, public, independent scaling |
| Migration job | Cloud Run v2 Job, uses API image, VPC Connector |
| IAM | `allUsers` invoker on both services (public access) |

> Image and env changes are ignored in Terraform lifecycle — Cloud Build manages deployments after initial creation.

### cloud\_build

GitHub-triggered CI/CD pipelines for API and frontend repositories.

- **Trigger:** push to configurable branch pattern (default `^staging_v1$`)
- **Config:** `cloudbuild.staging.yaml` in each repo
- **Substitutions:** pass sensitive values (DB credentials, API keys) via trigger variables

### gke

Google Kubernetes Engine cluster with autoscaling.

| Resource | Description |
|----------|-------------|
| Cluster | Workload Identity enabled, dedicated subnet |
| Node pool | Autoscaling (default 0–3 nodes), auto-repair, auto-upgrade |
| Subnet | `10.10.3.0/24` primary, `10.20.0.0/16` pods, `10.30.0.0/16` services |
| Firewall | Pods CIDR → VM on MySQL (3306) and Redis (6379) |
| Service account | Logging, monitoring, Artifact Registry read, Storage read |

### k8s\_workload

Kubernetes deployments with NGINX sidecar pattern.

| Resource | Description |
|----------|-------------|
| Namespace | Created if not `default` |
| ConfigMap (app) | Environment variables injected via `envFrom` |
| ConfigMap (nginx) | Reverse proxy config (port 80 → app port) |
| Deployment (app) | App container + NGINX sidecar, configurable resources |
| Deployment (worker) | Background worker (e.g. Sidekiq), optional (`worker_replicas > 0`) |
| Service | ClusterIP on port 80 |
| Ingress | NGINX Ingress class, optional host-based routing |

### storage

Google Cloud Storage buckets with per-bucket configuration (storage class, versioning, uniform access).

### monitoring

Email notification channel for Cloud Monitoring alerts. Only created when `alert_email` is set.

## Naming and labels

- **Prefix:** `{app_name}-{environment}-...` (e.g. `mvp-staging-vpc`)
- **Labels:** `app`, `env`, `managed_by = terraform`

## Key variables

| Variable | Default | Description |
|----------|---------|-------------|
| `project_id` | (required) | GCP project ID |
| `region` | `asia-southeast1` | GCP region |
| `environment` | `staging` | Environment name |
| `app_name` | `mvp` | Resource name prefix |
| `machine_type` | `e2-small` | VM instance type |
| `preemptible` | `false` | Use preemptible VM |
| `db_password` | (required) | MySQL password for VM |
| `github_owner` | (required) | GitHub org/user for Cloud Build |
| `api_repo_name` | (required) | API GitHub repository name |
| `fe_repo_name` | (required) | Frontend GitHub repository name |
| `api_branch_pattern` | `^staging_v1$` | API build trigger branch |
| `fe_branch_pattern` | `^staging_v1$` | Frontend build trigger branch |
| `gke_min_node_count` | `0` | GKE node pool minimum |
| `gke_max_node_count` | `3` | GKE node pool maximum |
| `k8s_namespace` | `mvp` | Kubernetes namespace |
| `k8s_app_image` | `gcr.io/cloudrun/hello` | App container image |
| `k8s_configmap_data` | `{}` | Environment variables for K8s |
| `gcs_buckets` | `{}` | Storage bucket definitions |
| `alert_email` | `""` | Monitoring notification email |
| `manage_google_project_services` | `true` | Let Terraform enable GCP APIs |

## Module dependency flow

```
networking ─┬─> firewall
             ├─> compute_engine ←── artifact_registry
             ├─> cloud_run
             └─> gke ──> k8s_workload

artifact_registry ──> cloud_build

monitoring (independent)
storage (independent)
```

## Traffic flow: User → GKE Deployment

```
                          Internet
                             │
                             ▼
                   ┌───────────────────┐
                   │  GCP Load Balancer │  (auto-provisioned by
                   │  (external IP)     │   NGINX Ingress Controller)
                   └────────┬──────────┘
                            │ :80 / :443
                            ▼
              ┌──────────────────────────────┐
              │  NGINX Ingress Controller     │  Helm: ingress-nginx
              │  (namespace: ingress-nginx)   │  replicas: 1
              │  Service type: LoadBalancer   │
              └──────────────┬───────────────┘
                             │ routes by host / path
                             ▼
              ┌──────────────────────────────┐
              │  Ingress                      │  mvp-ingress
              │  class: nginx                 │  path: / (Prefix)
              │  host: k8s_ingress_host       │
              └──────────────┬───────────────┘
                             │ :80
                             ▼
              ┌──────────────────────────────┐
              │  Service (ClusterIP)          │  mvp-svc
              │  selector: app=mvp,           │  port 80 → 80
              │            tier=web           │
              └──────────────┬───────────────┘
                             │
                             ▼
           ┌─────────────────────────────────────┐
           │  Pod (Deployment: mvp)               │
           │                                      │
           │  ┌─────────────┐   ┌──────────────┐ │
           │  │ nginx:alpine │   │ app container │ │
           │  │ (sidecar)   │   │ (Rails/Puma) │ │
           │  │ :80         │──▶│ :3000        │ │
           │  │             │   │              │ │
           │  │ proxy_pass  │   │ envFrom:     │ │
           │  │ → 127.0.0.1 │   │  ConfigMap   │ │
           │  └─────────────┘   └──────┬───────┘ │
           │                           │         │
           └───────────────────────────┼─────────┘
                                       │
                    ┌──────────────────┼──────────────────┐
                    │                  │                   │
                    ▼                  ▼                   ▼
          ┌──────────────┐  ┌──────────────┐   ┌──────────────┐
          │ MySQL :3306  │  │ Redis :6379  │   │ GCS Buckets  │
          │ (GCE VM)     │  │ (GCE VM)     │   │ (Storage)    │
          └──────────────┘  └──────────────┘   └──────────────┘

  Worker Pod (optional)
  ┌───────────────────────┐
  │ Deployment: mvp-worker│
  │ (e.g. Sidekiq)       │──▶ MySQL / Redis (same GCE VM)
  │ envFrom: ConfigMap    │
  └───────────────────────┘
```

**Key points:**

1. **NGINX Ingress Controller** (Helm chart) provisions a GCP external Load Balancer automatically via `Service type: LoadBalancer`
2. **Ingress resource** defines routing rules (host, path) that the controller watches
3. **ClusterIP Service** selects pods with `app=mvp, tier=web`
4. **Pod** runs two containers in a sidecar pattern: NGINX reverse proxy (:80) forwards to app (:3000) on localhost
5. **App container** reads environment variables from ConfigMap via `envFrom`
6. **GCE VM** hosts MySQL and Redis — GKE pods reach it via firewall rules allowing pods CIDR on ports 3306/6379
7. **Worker pods** (Sidekiq) connect to the same MySQL/Redis but have no inbound HTTP traffic

## Providers and versions

| Provider | Version |
|----------|---------|
| Terraform | >= 1.3 |
| `hashicorp/google` | >= 5.40.0, < 7.0.0 |
| `hashicorp/kubernetes` | >= 2.20.0, < 3.0.0 |
| `hashicorp/helm` | >= 2.10.0, < 3.0.0 |

## GCP APIs managed

`compute`, `artifactregistry`, `iap`, `logging`, `monitoring`, `cloudbuild`, `secretmanager`, `run`, `vpcaccess`, `container`

Set `manage_google_project_services = false` in `terraform.tfvars` to skip API management (enable them manually with `gcloud services enable ...`).

## Troubleshooting

### `terraform apply` fails with 403 / permission denied

1. **Check identity alignment:**
   ```bash
   gcloud auth list                          # active gcloud account
   gcloud config get-value project           # active project
   ```
2. **Refresh ADC:**
   ```bash
   gcloud auth application-default login
   gcloud auth application-default set-quota-project "$(gcloud config get-value project)"
   ```
3. **Check for service account override:** if `GOOGLE_APPLICATION_CREDENTIALS` is set, Terraform uses that instead of ADC:
   ```bash
   unset GOOGLE_APPLICATION_CREDENTIALS
   gcloud auth application-default login
   terraform apply
   ```

### 403 on `compute.networks.create` / `artifactregistry.repositories.create`

IAM is missing. Grant **Owner** or **Editor** (or specific roles like `roles/compute.networkAdmin`, `roles/artifactregistry.admin`) to the ADC identity on the project.

### 403 on `serviceusage` / `Permission denied to list services`

The ADC identity lacks permission to enable APIs. Either:

**Option A** — Grant **Service Usage Admin** (`roles/serviceusage.serviceUsageAdmin`) and keep `manage_google_project_services = true`.

If first full apply, enable APIs first to avoid dependency races:
```bash
terraform apply -target=google_project_service.enabled
terraform apply
```

**Option B** — Enable APIs manually and set `manage_google_project_services = false`:
```bash
gcloud services enable \
  compute.googleapis.com \
  artifactregistry.googleapis.com \
  iap.googleapis.com \
  logging.googleapis.com \
  monitoring.googleapis.com \
  cloudbuild.googleapis.com \
  secretmanager.googleapis.com \
  run.googleapis.com \
  vpcaccess.googleapis.com \
  container.googleapis.com \
  --project="$(gcloud config get-value project)"
```

If a previous apply left `google_project_service.*` in state:
```bash
terraform state list | grep google_project_service
terraform state rm 'google_project_service.enabled["compute.googleapis.com"]'   # repeat for each
```

### Cloud Build deploys to GCE

Terraform grants the default Cloud Build service account (`PROJECT_NUMBER@cloudbuild.gserviceaccount.com`) **Compute Instance Admin** and **IAP-Secured Tunnel User** for `gcloud compute ssh --tunnel-through-iap`. If using a custom build service account, grant the same roles manually (or set `grant_cloud_build_api_ssh_deploy = false`).

### Dedicated Terraform identity (CI/CD)

For automated pipelines, use a service account with `GOOGLE_APPLICATION_CREDENTIALS` (or Workload Identity) instead of personal ADC.
