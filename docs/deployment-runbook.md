# UC11 Deployment, Rollback & Cleanup Runbook

## 1. Remote State Bootstrap (Optional, Separate Step)

```bash
cd terraform/bootstrap
terraform init
terraform plan
terraform apply
```

Copy `terraform/backend.tf.example` to `terraform/backend.tf`, insert the bootstrapped bucket name, and run `terraform init -migrate-state` in `terraform/`.

## 2. Infrastructure Deployment

```bash
cd terraform
terraform fmt -recursive
terraform init
terraform validate
terraform plan -out=tfplan
# Review plan carefully, then:
terraform apply tfplan
```

After `terraform apply`, open **AWS Console → Developer Tools → Settings → Connections**, select `uc11-github-conn`, and click **Update pending connection** to authorize GitHub.

## 3. Staging & Production CI/CD Flow

1. Push changes to the `develop` branch (`git push origin develop`).
2. CodePipeline automatically runs `Source` → `Build` → `StagingDeploy` → `StagingInvalidation`.
3. Open `staging_cloudfront_url` and verify the `STAGING` banner, version, and UI.
4. In AWS CodePipeline, open `Approve_Production_Release` and click **Approve** (or **Reject** to halt release).
5. CodePipeline deploys the **same immutable `BuildArtifact`** to Production S3 and invalidates Production CloudFront.

## 4. Production Rollback Procedure

S3 versioning preserves previous object versions, **but S3 versioning alone is not an automatic website rollback**. To roll back Production:

1. Identify the last known-good commit/execution in AWS CodePipeline or list prior object versions in the Production S3 bucket:
   ```bash
   aws s3api list-object-versions --bucket <PRODUCTION_BUCKET> --prefix index.html
   ```
2. Restore the previous known-good version (for single-file fixes, copy the prior versionId; for multi-file Vite releases with hashed `assets/*.js|css`, download and extract the prior `BuildArtifact` zip from `uc11-static-website-cicd-artifacts-382767785200` or re-trigger the known-good commit):
   ```bash
   aws s3api copy-object \
     --bucket <PRODUCTION_BUCKET> \
     --copy-source "<PRODUCTION_BUCKET>/index.html?versionId=<PREVIOUS_VERSION_ID>" \
     --key index.html
   ```
3. Invalidate the Production CloudFront cache so edge nodes serve the restored version immediately:
   ```bash
   ./scripts/invalidate-cloudfront.sh <PRODUCTION_DISTRIBUTION_ID> "/*"
   ```
4. Verify `production_cloudfront_url` returns HTTP `200` and serves the restored version.

## 5. Final Resource Cleanup (`terraform destroy`)

After academic evaluation and evidence capture:

```bash
cd terraform
terraform destroy
```

If using the remote state bootstrap bucket, empty and destroy `terraform/bootstrap` separately, then verify in AWS CLI that no S3 buckets, CloudFront distributions, CodePipeline, or CodeBuild projects remain.
