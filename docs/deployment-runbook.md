# UC11 Deployment, Rollback & Cleanup Runbook

## 1. Remote State Bootstrap (Already Provisioned — Protected)

> **WARNING — Protect Remote State**: `uc11-terraform-state-382767785200` (`us-east-1`) has `force_destroy = false` and holds `uc11/terraform.tfstate`. **Never** destroy or empty this bucket while main infrastructure exists.

```bash
cd terraform/bootstrap
terraform init
terraform plan
terraform apply
```

## 2. Infrastructure Deployment (`enable_cloudfront = false` vs `true`)

- **Current CloudFront-Disabled State (`enable_cloudfront = false`)**:
  While AWS Support Case `179716521100392` is pending, Terraform provisions `29/34` resources (S3 buckets, OACs, IAM, CodeBuild, 7-stage CodePipeline, CloudWatch). Invalidation stages log `TEMPORARY SKIP` and do **not** call CloudFront.
- **Activating CloudFront After AWS Support Approval**:
  Set `enable_cloudfront = true` (or `-var="enable_cloudfront=true"`), review the fresh plan (`5 to add, 3 to change, 0 to destroy`), and apply:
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

> **WARNING — Destructive Operation**: Only run `terraform destroy` **after** final academic evaluation and evidence capture.

1. Destroy main infrastructure first:
   ```bash
   cd terraform
   terraform destroy
   ```
2. **Only after** confirming `terraform state list` in `terraform/` is empty, empty `uc11-terraform-state-382767785200` (including all object versions and delete markers) and run:
   ```bash
   cd terraform/bootstrap
   terraform destroy
   ```
