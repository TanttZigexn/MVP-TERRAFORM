# Terraform (GCP Infrastructure)

Terraform >= 1.3 | Google provider >= 5.40.0 | Region: asia-southeast1

## Commands

```bash
cd terraform/environments/staging
terraform init       # Initialize (downloads providers, configures backend)
terraform plan       # Preview changes
terraform apply      # Apply changes
terraform destroy    # Tear down (use with caution)
```

## Structure

```
terraform/
  environments/
    staging/
      main.tf              Module composition, IAM, API enablement
      variables.tf         All input variables with defaults
      outputs.tf           Stack outputs (IPs, service names)
      backend.tf           GCS remote state config
      terraform.tfvars     Actual values (GITIGNORED, sensitive)
      terraform.tfvars.example  Template for tfvars
  modules/
    networking/            VPC, public/private subnets, Cloud Router, NAT, VPC Connector
    firewall/              HTTP/HTTPS public access, SSH via IAP only
    artifact_registry/     Docker repository with cleanup policies
    compute_engine/        GCE instance (e2-small) with Docker + gcloud startup
    cloud_run/             API and FE Cloud Run services
    cloud_build/           GitHub-triggered CI/CD pipelines
    monitoring/            Email notification channel
    gke/                   GKE cluster, node pool (autoscaling min=0), subnet, firewall
    k8s_workload/          K8s Deployment + ConfigMap (envFrom)
```

## Naming convention

- Resource prefix: `{app_name}-{environment}-...` (e.g. `the-s-staging-vpc`)
- Labels: `app`, `env`, `managed_by = terraform`

## Key variables

| Variable | Default | Description |
|----------|---------|-------------|
| `project_id` | (required) | GCP project ID |
| `region` | asia-southeast1 | GCP region |
| `environment` | staging | Environment name |
| `app_name` | the-s | App name prefix |
| `machine_type` | e2-small | VM instance type |
| `github_owner` | (required) | GitHub org/user for Cloud Build |
| `api_branch_pattern` | ^staging_v1$ | Branch trigger for API builds |
| `fe_branch_pattern` | ^staging_v1$ | Branch trigger for FE builds |
| `gke_min_node_count` | 0 | GKE node pool minimum nodes |
| `gke_max_node_count` | 3 | GKE node pool maximum nodes |
| `k8s_namespace` | the-s | K8s namespace for workloads |
| `k8s_configmap_data` | {} | ConfigMap key-value data |

## State management

- Backend: GCS bucket (`gs://${PROJECT_ID}-tfstate`)
- Copy `backend.tf.example` to `backend.tf` and fill in project ID
- Copy `terraform.tfvars.example` to `terraform.tfvars` and fill in values

## Module dependency flow

```
networking -> firewall (uses VPC, subnet)
networking -> compute_engine (uses subnet, VPC connector)
networking -> cloud_run (uses VPC connector)
artifact_registry -> compute_engine (pulls images)
artifact_registry -> cloud_build (pushes images)
networking -> gke (uses VPC for cluster subnet)
gke -> k8s_workload (kubernetes provider uses cluster credentials)
```

## IAM roles assigned to VM service account

run.admin, iam.serviceAccountUser, logging.logWriter, artifactregistry.writer, cloudbuild.builds.builder, compute.instanceAdmin.v1, compute.osLogin, iap.tunnelResourceAccessor, storage.admin

## GCP APIs managed

compute, artifactregistry, iap, logging, monitoring, cloudbuild, secretmanager, run, vpcaccess, container
