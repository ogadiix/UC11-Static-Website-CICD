# UC11 Deployment, Rollback & Cleanup Runbook

## 1. Remote State Bootstrap (Already Provisioned — Protected)

> **WARNING — Protect Remote State**: `uc11-terraform-state-382767785200` (`us-east-1`) has `force_destroy = false` and holds `uc11/terraform.tfstate`. **Never** delete, empty, or destroy this bucket while it is configured as the active Terraform backend or while any main infrastructure exists.

```bash
cd terraform/bootstrap
terraform init
terraform plan
terraform apply
```

## 2. Infrastructure Deployment (`enable_cloudfront = false` vs `true`)

- **Current CloudFront-Disabled State (`enable_cloudfront = false`)**:
  While AWS Support Case `179716521100392` is pending, Terraform provisions the S3 buckets, OACs, IAM roles/policies, CodeBuild projects, 7-stage CodePipeline, and CloudWatch log groups/dashboard/build alarm. Invalidation stages log `TEMPORARY SKIP` and do **not** call CloudFront.
- **Activating CloudFront After AWS Support Approval**:
  Set `enable_cloudfront = true` (or pass `-var="enable_cloudfront=true"`), generate and review a fresh `terraform plan` (never assume resource counts without inspecting the fresh plan output), and apply only after explicit review:
  ```bash
  cd terraform
  terraform fmt -recursive
  terraform init
  terraform validate
  terraform plan -var="enable_cloudfront=true" -out=uc11-cloudfront.tfplan
  terraform apply uc11-cloudfront.tfplan
  ```

## 3. Staging & Production CI/CD Flow

> **WARNING — Production Gate**: **Never** approve `ManualApproval` (`Approve_Production_Release`) or deploy directly to `uc11-static-website-cicd-production-382767785200` without first verifying the Staging deployment.

1. Push changes to `develop` (`git push origin develop`).
2. CodePipeline runs `Source` → `Build` → `StagingDeploy` → `StagingInvalidation`.
3. Inspect Staging (`uc11-static-website-cicd-staging-382767785200`, or the Staging CloudFront URL once enabled).
4. Approve `Approve_Production_Release` in AWS CodePipeline to deploy the **same immutable `BuildArtifact`** to Production S3.

### Commands Unavailable Until CloudFront Verification (Case `179716521100392`)
The following commands require live CloudFront distributions and are **unavailable** while `enable_cloudfront = false`:
- `./scripts/invalidate-cloudfront.sh <DISTRIBUTION_ID> "/*"`
- `./scripts/verify-deployment.sh <BUCKET> <CLOUDFRONT_HTTPS_URL>` (CloudFront `200 OK` check)

## 4. Production Rollback Procedure

S3 versioning preserves previous object versions, **but S3 versioning alone is not an automatic website rollback**.

1. List prior object versions in Production S3:
   ```bash
   aws s3api list-object-versions --bucket <PRODUCTION_BUCKET> --prefix index.html
   ```
2. Restore the previous known-good version (for single-file fixes, copy the prior `VersionId`; for multi-file Vite releases with hashed `assets/*.js|css`, download and extract the prior `BuildArtifact` zip from `uc11-static-website-cicd-artifacts-382767785200`):
   ```bash
   aws s3api copy-object \
     --bucket <PRODUCTION_BUCKET> \
     --copy-source "<PRODUCTION_BUCKET>/index.html?versionId=<PREVIOUS_VERSION_ID>" \
     --key index.html
   ```
3. *(Once CloudFront is enabled)* Invalidate Production CloudFront cache:
   ```bash
   ./scripts/invalidate-cloudfront.sh <PRODUCTION_DISTRIBUTION_ID> "/*"
   ```

## 5. Final Resource Cleanup (`terraform destroy`)

> **WARNING — Destructive Operation**: Only perform cleanup **after** final academic evaluation, evidence capture, explicit user authorization, and review of a fresh `terraform plan -destroy` output.

1. **Destroy Main Infrastructure First** (while the remote state bucket and `uc11/terraform.tfstate` remain intact):
   ```bash
   cd terraform
   terraform plan -destroy -out=uc11-destroy.tfplan
   # Review the destroy plan carefully, then after explicit authorization:
   terraform apply uc11-destroy.tfplan
   ```
2. **Preserve Remote State Until Safe Migration**:
   Do **not** manually empty `uc11-terraform-state-382767785200` while `terraform/backend.tf` points to it, and never delete state objects solely because `terraform state list` returns empty (an empty state list may indicate a backend mismatch rather than zero AWS resources — verify directly in AWS CLI/Console first).
3. **Migrate Off the S3 Backend Before Bootstrap Teardown**:
   Once all dependent main infrastructure is confirmed destroyed in AWS:
   - Remove or rename `terraform/backend.tf` and run `terraform -chdir=terraform init -migrate-state` (or pull a local backup via `terraform -chdir=terraform state pull > backup.tfstate` for archival) so `terraform/` no longer depends on the S3 backend.
   - Only after the backend is disconnected and state is archived/migrated, archive or remove the remaining state object versions in `uc11-terraform-state-382767785200` and run `terraform -chdir=terraform/bootstrap plan -destroy` followed by `terraform -chdir=terraform/bootstrap apply` after explicit authorization.
