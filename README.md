# Terraform — THE_S (GCP)

IaC for VPC, firewall, Artifact Registry, staging API VM, and optional Cloud SQL / Cloud Run / email alerting.

## After `gcloud auth login` — what to do next

### Multiple Google accounts (important)

`gcloud` and **Terraform** do not share the same default credential file:

- **gcloud:** `gcloud auth list` — the line with `*` is the active account for `gcloud` / `gsutil`.
- **Terraform:** uses **Application Default Credentials (ADC)** — created with `gcloud auth application-default login`.

They **can be two different Gmail accounts**. The GCP project must be one where **both** identities have the access you need (or align them to the same user).

```bash
# A) Pick the Google account that owns the project / billing
gcloud config set account YOUR_EMAIL@gmail.com
gcloud auth list

# # B) Pick the project
gcloud config set project YOUR_PROJECT_ID
gcloud config get-value project
```

In `terraform.tfvars`, set `project_id` to the same project id as `gcloud config get-value project`.

Then, in order:

1. **ADC for Terraform** (required):

   ```bash
   gcloud auth application-default login
   ```

   In the browser, pick the **same** Google account as step A.

2. **Sync ADC quota project** (clears “quota project does not match”):

   ```bash
   gcloud auth application-default set-quota-project "$(gcloud config get-value project)"
   ```

   `gcloud auth login` **alone** is **not enough** for Terraform — you need `application-default login` and `set-quota-project` as above.

3. **Install Terraform** (if missing): https://developer.hashicorp.com/terraform/install

4. **Create remote state bucket** (once; `PROJECT_ID` from `gcloud config get-value project`):

   ```bash
   export PROJECT_ID=$(gcloud config get-value project)
   gsutil mb -l asia-southeast1 "gs://${PROJECT_ID}-tfstate" 2>/dev/null || true
   gsutil versioning set on "gs://${PROJECT_ID}-tfstate"
   ```

5. **Backend:** copy `backend.tf.example` → `backend.tf` in the environment folder; set `bucket` to match the bucket you created (often `${PROJECT_ID}-tfstate`).

6. **Variables:** copy `terraform.tfvars.example` → `terraform.tfvars`. **`project_id` must match** `gcloud config get-value project` (same project as ADC quota in step **2**). Do not commit `terraform.tfvars` (listed in `.gitignore`).

7. **Apply:**

   ```bash
   cd terraform/environments/staging
   terraform init
   terraform plan
   terraform apply
   ```

8. **After apply:** use outputs `api_instance_external_ip` and `ssh_via_iap_hint` — for Cloud Build set `_GCE_INSTANCE` to output `api_instance_name`. Continue with `api/README.md` (MySQL, env file, deploy script).

9. **Cloud Build → GCE deploy (`deploy-gce`):** Terraform grants the **default** Cloud Build service account (`PROJECT_NUMBER@cloudbuild.gserviceaccount.com`) **Compute Instance Admin** and **IAP-Secured Tunnel User** so `gcloud compute ssh --tunnel-through-iap` can add its SSH key to metadata and open the tunnel. If your trigger uses a **custom build service account**, grant that principal the same roles (or set `grant_cloud_build_api_ssh_deploy = false` and manage IAM yourself). Then `terraform apply` again if you pull this change after an older apply.

### If `terraform apply` fails with permission / wrong project

Re-check: `gcloud auth list` (`*` is the intended account), `gcloud config get-value project`, then run `application-default login` and `set-quota-project` again for that project.

### `gcloud` can create a VPC but `terraform apply` returns 403

This is **not** because Terraform resource names are wrong: GCP returns 403 for the **identity embedded in the token** Terraform sends. Common cases:

1. **`gcloud auth login` ≠ ADC** — Terraform only reads ADC. Run `gcloud auth application-default login` and choose the **same** account as `gcloud auth list` (line with `*`).
2. **`GOOGLE_APPLICATION_CREDENTIALS`** points to a **service account JSON** with limited roles — Terraform prefers that file and **ignores** the `gcloud` user. In the same shell you use for Terraform:

   ```bash
   unset GOOGLE_APPLICATION_CREDENTIALS
   gcloud auth application-default login
   terraform apply
   ```

**Quick check: which identity is ADC using?**

```bash
ACCESS_TOKEN="$(gcloud auth application-default print-access-token)"
curl -sS "https://www.googleapis.com/oauth2/v1/tokeninfo?access_token=${ACCESS_TOKEN}" | head -c 500
```

Compare `email` (if present) with the account that succeeds with `gcloud` — they should **match**, and that principal needs **Editor** or **Owner** (or equivalent roles) on the project in IAM.

### 403: `compute.networks.create` / `artifactregistry.repositories.create`

After ADC is aligned, if 403 persists then **IAM is missing** for that identity: Console → IAM → add **Owner** or **Editor** for that Google account; or compose least privilege: `roles/compute.networkAdmin`, `roles/artifactregistry.admin`, `roles/compute.instanceAdmin.v1`, `roles/iam.serviceAccountAdmin`, etc.

Wait a few seconds after IAM changes, then `terraform apply` again. If you changed IAM principals, run `gcloud auth application-default login` again for the correct user.

### 403: `Permission denied to list services` / `serviceusage` / `AUTH_PERMISSION_DENIED`

Terraform uses ADC to **enable / list APIs** (`google_project_service`). That user lacks permission on the project (or ADC is a different account than the project owner).

**Option A — Fix IAM (recommended if you own the project):**

- Console → **IAM & Admin** → select the project → grant the ADC Google account **Owner** or **Editor**, or at minimum **Service Usage Admin** (`roles/serviceusage.serviceUsageAdmin`).
- Run `gcloud auth application-default login` again, then `terraform apply` (keep `manage_google_project_services = true` or omit it in `tfvars`).

**If `manage_google_project_services = true`:** on first full apply, enable APIs first to avoid races:

```bash
terraform apply -target=google_project_service.enabled
terraform apply
```

**Option B — Enable APIs with `gcloud`, Terraform skips Service Usage:**

1. Use an account that can enable APIs (often the project owner):

   ```bash
   gcloud services enable \
     compute.googleapis.com \
     artifactregistry.googleapis.com \
     iap.googleapis.com \
     logging.googleapis.com \
     monitoring.googleapis.com \
     cloudbuild.googleapis.com \
     secretmanager.googleapis.com \
     --project="$(gcloud config get-value project)"
   ```

2. In `terraform.tfvars`:

   ```hcl
   manage_google_project_services = false
   ```

3. Run `terraform apply` again.

If a previous run left `google_project_service.*` in state and you switched to option B, remove them from state then apply:

```bash
terraform state list | grep google_project_service
terraform state rm 'google_project_service.enabled["compute.googleapis.com"]'   # repeat for each entry still in state
```

### Google account permissions

You typically need **Owner** or at least **Editor** plus ability to enable APIs / adjust IAM. If `apply` reports missing permissions, add the appropriate roles on the project.

### Dedicated Terraform identity (later)

Prefer a service account + `GOOGLE_APPLICATION_CREDENTIALS` (or Workload Identity) instead of personal ADC for CI/CD `terraform apply`.

## Layout

| Path | Description |
|------|-------------|
| `modules/networking` | VPC, public/private subnets, Cloud Router + NAT |
| `modules/firewall` | Public HTTP/HTTPS, SSH via IAP only |
| `modules/artifact_registry` | Docker repository (API/FE) |
| `modules/compute_engine` | `e2-small` VM, Docker + `gcloud` via startup script |
| `modules/cloud_sql` | Stub (no resources yet) — extend when using Cloud SQL |
| `modules/cloud_run` | Stub — add service + IAM when frontend image exists |
| `modules/monitoring` | Email notification channel (when `alert_email` is set) |
| `environments/staging` | Staging stack (only environment in this repo) |

## Naming and labels

Prefix: `{app_name}-{environment}-...` (default `app_name = the-s`). Labels: `app`, `env`, `managed_by = terraform`.
