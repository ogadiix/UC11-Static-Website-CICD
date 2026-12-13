# UC11 — Spoken Project Introduction & Memory Cues

## 1. Three-Minute Project Introduction

### Why
Manual static-website deployments—uploading files through the AWS Console or enabling public Amazon S3 website hosting—introduce three operational risks: accidental public bucket exposure, environment drift between staging and production, and stale edge caches serving outdated assets. My project, **UC11 — Static Website CI/CD with Amazon S3, CloudFront, and Multi-Environment Deployment**, solves those problems with automated Infrastructure as Code and a controlled release pipeline. `[CONFIRM MY CONTRIBUTION]`

### What
The workload being deployed is a responsive, eight-section College Department of Information Technology portal built with HTML5, CSS3, ES-module JavaScript, and Vite. Rather than introducing an unnecessary backend API, database, or VPC, Vite bundles and minifies the site into `dist/` and renders department data along with an explicit `STAGING` or `PRODUCTION` environment banner and build metadata from a single immutable artifact.

### How
All AWS infrastructure is declared in modular Terraform targeting `us-east-1`, backed by a separately bootstrapped, encrypted, versioned S3 remote-state bucket using native S3 state locking (`use_lockfile = true`). Staging and Production are strictly isolated with separate private S3 buckets (all four Block Public Access settings enabled and `AES256` encryption), separate CloudFront Origin Access Controls (OACs using SigV4), and a target CloudFront HTTPS layer configured with `TLSv1.2_2021` minimum protocol version.

On the CI/CD side, pushing to the `develop` branch triggers a seven-stage **AWS CodePipeline V2** workflow through OAuth-based **AWS CodeConnections**: `Source`, `Build`, `StagingDeploy`, `StagingInvalidation`, `ManualApproval`, `ProductionDeploy`, and `ProductionInvalidation`. In the `Build` stage, CodeBuild runs `npm ci`, linting, `npm audit --audit-level=high`, Vite minification, and artifact checks to produce one `BuildArtifact`. That exact artifact is deployed to Staging S3, paused at `ManualApproval` for human verification, and promoted unchanged to Production S3.

### Challenge and Trade-off
During provisioning, two real-world AWS account constraints surfaced. First, CodeBuild initially failed with a `0.0` concurrency quota for Linux/Small containers (`L-9D07B6EF`), which was resolved via AWS Service Quotas (currently `15.0`). Second, CloudFront distribution creation hit an AWS account-verification `403 AccessDenied` (Support Case `179716521100392`). Rather than weakening S3 privacy or bypassing the pipeline, we introduced an `enable_cloudfront = false` feature flag in Terraform and an `if/else/fi` `TEMPORARY SKIP` guard in the invalidation project. This trade-off kept IAM least-privilege intact and allowed us to deploy and verify the pipeline without falsely claiming live CloudFront invalidations.

### Current State and Next Step
As verified in AWS (`us-east-1`), the S3 state bucket, private Staging/Production/Artifact S3 buckets, both CloudFront OACs, IAM roles, CodeConnections (`AVAILABLE`), CodeBuild projects, CloudWatch logs/dashboard/build alarm, and the seven-stage CodePipeline are live, and Staging S3 deployments have succeeded and paused at `ManualApproval`. CloudFront distributions (`0` live), OAC bucket policies, real invalidations, and Production deployment remain pending AWS Support Case `179716521100392`. Once CloudFront is approved, the next step is flipping `enable_cloudfront = true`, applying the reviewed plan, verifying both HTTPS URLs and S3 `403` isolation, and testing Production promotion.

---

## 2. Thirty-Second Version

UC11 is a Terraform-managed, seven-stage AWS CodePipeline CI/CD system that builds and delivers a Vite-minified static College IT Department website across isolated Staging and Production environments in `us-east-1`. A push to `develop` triggers CodeBuild to run linting, `npm audit`, minification, and tests into one immutable `BuildArtifact`, deploys it to a private Staging S3 bucket, pauses at `ManualApproval`, and promotes that identical artifact to Production. Currently, the S3 buckets, OACs, CodeBuild, and pipeline are live with Staging S3 deployments verified, while the CloudFront distributions and Production release remain pending AWS account verification (Support Case `179716521100392`).

---

## 3. Key Points to Remember

- **Static workload, no backend/VPC**: HTML/CSS/JS + Vite into `dist/` — zero EC2, RDS, or containers.
- **One immutable `BuildArtifact`**: Built once in Staging, promoted unchanged to Production after `ManualApproval`.
- **Private S3 + OAC (SigV4)**: Target uses S3 REST origins (`bucket_regional_domain_name`), never public S3 website endpoints.
- **Separate Bootstrap State**: `terraform/bootstrap/` creates the `force_destroy = false` S3 state bucket; root uses `use_lockfile = true`.
- **Feature-Flagged CloudFront**: `enable_cloudfront = false` unblocked Staging CI/CD; `TEMPORARY SKIP` is **not** a live invalidation.
- **Quota & Support Case**: CodeBuild `L-9D07B6EF` is now `15.0`; CloudFront Case `179716521100392` is still pending (`0` distributions live).
- **TLS & Custom Domain**: CloudFront targets `TLSv1.2_2021` with default certificates (`enable_custom_domain = false`).

---

## 4. Architecture Walkthrough in 60 Seconds

1. Developer pushes a commit to `develop` on GitHub.
2. AWS CodeConnections (`AVAILABLE`) notifies AWS CodePipeline V2 (`SUPERSEDED` mode).
3. Stage 1 (`Source`) pulls `SourceArtifact` into the encrypted S3 artifact bucket.
4. Stage 2 (`Build`) runs `npm ci`, `lint`, `npm audit`, `vite build`, and `test`, outputting `BuildArtifact`.
5. Stage 3 (`StagingDeploy`) extracts `BuildArtifact` into the private Staging S3 bucket.
6. Stage 4 (`StagingInvalidation`) runs `TEMPORARY SKIP` while `enable_cloudfront = false` (or `create-invalidation /*` once live).
7. Stage 5 (`ManualApproval`) pauses the pipeline for human verification of Staging.
8. Stage 6 (`ProductionDeploy`) deploys the identical `BuildArtifact` to Production S3.
9. Stage 7 (`ProductionInvalidation`) clears Production CloudFront edge cache once enabled.

---

## 5. Claims I Must Not Make Yet

- Do **not** claim CloudFront distributions or `https://*.cloudfront.net` URLs are live (`0` distributions observed).
- Do **not** claim `TEMPORARY SKIP` is a completed CloudFront cache invalidation.
- Do **not** claim Production deployment has been executed or approved (`ProductionDeploy` is `None`).
- Do **not** claim `production_5xx` alarm or end-to-end S3 `403` vs CloudFront `200` tests have run in AWS.
- Do **not** claim custom-domain ACM/Route 53 is active (`enable_custom_domain = false`).
- Do **not** claim `terraform validate` proves cloud resources exist or are production-ready.
