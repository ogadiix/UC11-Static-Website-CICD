# UC11 Viva Master Guide

---

## 1. 3-Minute Project Introduction

> "Hello everyone. My project is **UC11 – Static Website CI/CD with S3, CloudFront and Multi-Environment**, built for the IT317E DevOps Engineering course.
>
> The core problem we solved is that static websites are often hosted using public S3 website endpoints or manual console uploads, which introduces security exposure, environment drift between staging and production, and stale CDN caches.
>
> We built a responsive, 8-section College IT Department static web application using HTML5, CSS3, modular JavaScript, and Vite, which minifies HTML, CSS, and JavaScript into `dist/` and displays environment (`STAGING` vs `PRODUCTION`) and build metadata from a single immutable artifact.
>
> Our target infrastructure is 100% Infrastructure as Code in Terraform, deployed in `us-east-1` with a bootstrapped, encrypted, versioned S3 remote state bucket (`uc11-terraform-state-382767785200`) using native S3 state locking (`use_lockfile = true`). Staging and Production are designed with separate private S3 buckets (all four Block Public Access settings enabled, SSE-S3 encryption, and versioning), separate CloudFront Origin Access Controls (OACs using SigV4), and separate CloudFront distributions enforcing HTTPS.
>
> For CI/CD, pushing to the `develop` branch triggers our 7-stage **AWS CodePipeline V2** (`Source` → `Build` → `StagingDeploy` → `StagingInvalidation` → `ManualApproval` → `ProductionDeploy` → `ProductionInvalidation`) via OAuth-based **AWS CodeConnections**. CodeBuild enforces `npm ci`, linting, `npm audit --audit-level=high`, Vite minification, and artifact tests, deploys to Staging S3, pauses at `ManualApproval`, and promotes that exact same `BuildArtifact` to Production.
>
> Currently, 29 of 34 main AWS resources and all 4 bootstrap state resources are live in AWS, and Staging S3 deployments (`f400a223` and `6a764f3b`) have succeeded (with invalidation logging `TEMPORARY SKIP`) and paused cleanly at `ManualApproval`, while the two CloudFront distributions are **not yet provisioned** pending AWS Support account verification (Case `179716521100392`)."

---

## 2. 5-Minute Technical Architecture Explanation

1. **Frontend & Single-Artifact Design (`website/`, `vite.config.js`)**:
   - Vite bundles ES modules and minifies JS/CSS with `esbuild` plus a custom `minifyHtmlPlugin()` into `dist/`.
   - `website/js/config.js` resolves `STAGING` vs `PRODUCTION` via `?env=` query overrides, configured hostnames, or `VITE_APP_ENV` fallback so **one immutable `BuildArtifact`** works identically in Staging and Production.
2. **Storage & OAC Security (`terraform/storage.tf`, `terraform/cloudfront.tf`)**:
   - Three private S3 buckets (`staging`, `production`, `artifacts`) in `us-east-1` with Block Public Access, `AES256` SSE-S3, versioning, and 30-day noncurrent-version lifecycle expiration.
   - CloudFront uses S3 REST origins (`bucket_regional_domain_name`), never S3 website endpoints, authenticated via SigV4 OACs (`E1X4FAA7HE2NYG`, `E9AIJWQIU9XHD`). Bucket policies allow `s3:GetObject` only from `cloudfront.amazonaws.com` conditioned on `AWS:SourceArn`, and explicitly deny `aws:SecureTransport = false`.
3. **7-Stage CI/CD & Least-Privilege IAM (`terraform/pipeline.tf`, `terraform/iam.tf`, `buildspec.yml`)**:
   - `Source` (`CodeStarSourceConnection` on `develop`) → `Build` (`uc11-static-website-cicd-build`) → `StagingDeploy` (S3) → `StagingInvalidation` (`uc11-static-website-cicd-invalidate`) → `ManualApproval` → `ProductionDeploy` (same `BuildArtifact`) → `ProductionInvalidation`.
   - `uc11-static-website-cicd-codepipeline-role` and `uc11-static-website-cicd-codebuild-role` use strictly scoped resource ARNs (zero wildcards on S3, CodeBuild, or CloudFront).
4. **Terraform State & Decoupling (`terraform/bootstrap/`, `terraform/variables.tf`)**:
   - Separate bootstrap bucket (`force_destroy = false`) stores `uc11/terraform.tfstate` with `use_lockfile = true`.
   - `enable_cloudfront = false` cleanly decouples CodePipeline, IAM, and CloudWatch from the pending CloudFront verification, with an explicit `if/else/fi` `TEMPORARY SKIP` guard in `invalidate`.
5. **Monitoring, Cost & Rollback (`terraform/monitoring.tf`, `docs/`)**:
   - 14-day CloudWatch log retention, `codebuild-failure` alarm, `production-5xx` alarm, and CloudWatch dashboard. Total cost: **\$0.00–\$0.40/month**.

---

## 3. 5-Minute Live Demonstration Sequence

1. **Minute 0:00–1:00**: Show `docs/architecture.md` and `git log -5 --oneline` (`da515f5` on `develop`, clean working tree).
2. **Minute 1:00–2:15**: Show `http://localhost:5173/?env=staging` and `?env=production`, then run `npm run lint && npm test && npm run build && npm audit --audit-level=high`.
3. **Minute 2:15–3:45**: Run `terraform -chdir=terraform state list` (`29` resources), `aws s3api get-public-access-block` on Staging, `aws cloudfront list-origin-access-controls`, and `aws s3 ls s3://uc11-static-website-cicd-staging-382767785200/ --recursive`.
4. **Minute 3:45–5:00**: Show CodePipeline `get-pipeline-state` (`6a764f3b` Succeeded through `StagingInvalidation`, `f400a223` paused at `ManualApproval`), CodeBuild `TEMPORARY SKIP` log, and `docs/deployment-runbook.md` rollback + `terraform plan -var="enable_cloudfront=true"` (`5 to add, 3 to change, 0 to destroy`).

---

## 4. 30 Difficult Technical Viva Questions & Answers

1. **Why can't CloudFront OAC work with an S3 static website endpoint?**  
   S3 website endpoints only support HTTP and public bucket/object reads and do not support AWS SigV4 authentication; OAC signs requests with SigV4 against the S3 REST API endpoint (`bucket_regional_domain_name`).
2. **How do you prevent a Staging CloudFront distribution from reading the Production S3 bucket?**  
   Each bucket policy constrains `Condition.StringEquals["AWS:SourceArn"]` to its single matching CloudFront distribution ARN.
3. **Why did we add `DenyInsecureTransport` (`aws:SecureTransport = false`) on S3 if Block Public Access is already enabled?**  
   Defense in depth: even authorized IAM principals (CodePipeline/CodeBuild) are blocked from making unencrypted HTTP requests to S3.
4. **Why did CodeBuild's `exit 0` fail in `StagingInvalidation` during execution `018b6193`, and how did you fix it?**  
   In CodeBuild `commands:`, each list item runs in its own shell context; `exit 0` only exited the first item, so CodeBuild still ran the next `aws cloudfront create-invalidation` item. Wrapping `if/else/fi` in a single YAML multiline (`|`) block with `set -e` fixed it (`da515f5`).
5. **How does `use_lockfile = true` in Terraform S3 backend work without DynamoDB?**  
   Terraform `>= 1.10` writes a conditional `.tflock` object (`If-None-Match: *`) directly in the S3 state bucket, providing atomic distributed locking without DynamoDB cost.
6. **Why is `terraform/bootstrap/` kept as a separate Terraform root from `terraform/`?**  
   Chicken-and-egg problem: the S3 state bucket must exist before `terraform/backend.tf` can initialize against it; keeping `force_destroy = false` in `bootstrap/` also protects state during `terraform destroy` of the main stack.
7. **Why did `aws codebuild start-build` fail standalone with `InvalidInputException`?**  
   Projects with `source.type = CODEPIPELINE` and `artifacts.type = CODEPIPELINE` expect CodePipeline to supply the S3 `SourceArtifact` and artifact output location.
8. **What does `executionMode = SUPERSEDED` in CodePipeline V2 mean when two commits are pushed back-to-back?**  
   Newer executions (`6a764f3b`) overtake and supersede older waiting executions (`f400a223`) at stages, ensuring Staging/Production converge on the latest commit rather than queuing stale builds.
9. **Why is promoting the exact `BuildArtifact` from Staging to Production better than rebuilding in a Production stage?**  
   "Build once, deploy many" guarantees Production receives the exact tested, audited, minified bytes verified in Staging, preventing dependency drift between build times.
10. **If Vite generates hashed filenames (`main-<hash>.js`), why do we still need CloudFront invalidation (`/*`)?**  
    Because `index.html` itself is cached at CloudFront edge POPs; without invalidating `/*` (or `/index.html`), users receive stale `index.html` referencing old asset hashes.
11. **Why is S3 versioning not an automatic website rollback?**  
    S3 versioning retains old `VersionId`s, but CloudFront and S3 always serve `IsLatest = True`. Rollback requires copying/restoring the prior `VersionId`s (or prior `BuildArtifact`) as new latest objects and invalidating CloudFront.
12. **What happens in a Vite multi-file rollback if you only restore `index.html`?**  
    If the old hashed JS/CSS files were deleted, `index.html` would 404. Because S3 versioning retains old hashed assets and CodePipeline S3 deploy doesn't purge old versions, restoring the prior `BuildArtifact` + `index.html` keeps all references valid.
13. **Why did `AccountLimitExceededException` happen on CodeBuild in a new AWS account?**  
   New AWS accounts can have a `0.0` default quota on `L-9D07B6EF` (`Concurrently running builds for Linux/Small environment`); requesting a Service Quotas increase raised it to `15.0`.
14. **Why does CloudFront `custom_error_response` map `403` to `200 /index.html`?**  
   For SPAs/deep links on private S3, missing keys return `403` from S3 (when `s3:ListBucket` is omitted from OAC); mapping `403` to `/index.html` serves the app cleanly while direct S3 access still returns `403`.
15. **How does `website/js/config.js` distinguish Staging from Production when both use `*.cloudfront.net`?**  
   It supports `?env=staging`/`?env=production` overrides, `STAGING_HOSTS`/`PRODUCTION_HOSTS` arrays (populated only with real CloudFront domains after apply), and defaults safely to `STAGING`.
16. **Why does `terraform/main.tf` not need an `alias = "us_east_1"` provider?**  
   Because all regional resources (S3, CodeBuild, CodePipeline, ACM, CloudWatch) are already in `us-east-1`, matching CloudFront's required ACM region.
17. **What would break if you moved the S3 buckets to `ap-south-1` while keeping ACM in `us-east-1`?**  
   CloudFront still works globally, but CodePipeline's artifact bucket must be in the same region as CodePipeline (`us-east-1` or `ap-south-1`), and ACM for CloudFront would require a second `provider "aws" { alias = "us_east_1" }`.
18. **How does `aws_iam_role_policy.codebuild` avoid wildcard `*` permissions on CloudFront?**  
   It uses a `dynamic "statement"` block that adds `cloudfront:CreateInvalidation` and `GetInvalidation` scoped strictly to `[aws_cloudfront_distribution.staging[0].arn, aws_cloudfront_distribution.production[0].arn]` only when `enable_cloudfront = true`.
19. **Why is `codepipeline:StartPipelineExecution` not granted to CodeBuild?**  
   Principle of least privilege: CodeBuild only builds/invalidates; CodePipeline orchestrates stages.
20. **What happens if `npm audit --audit-level=high` finds a high-severity CVE in `package-lock.json`?**  
   Because `|| true` was removed in `buildspec.yml`, CodeBuild exits non-zero in `PRE_BUILD`, halting CodePipeline before `StagingDeploy` and triggering `codebuild-failure` alarm.
21. **Why use `npm ci` instead of `npm install` in `buildspec.yml`?**  
   `npm ci` enforces exact versions from `package-lock.json`, fails if `package.json` and lockfile diverge, and is faster and reproducible in CI.
22. **Why is `PriceClass_100` chosen for CloudFront?**  
   Uses North America and Europe edge locations only, minimizing data transfer cost for an academic project compared to `PriceClass_All`.
23. **How do S3 lifecycle rules and CloudWatch log retention control costs?**  
   S3 lifecycle aborts incomplete multipart uploads after 7 days and expires noncurrent versions after 30 days; CloudWatch log groups expire logs after 14 days.
24. **Why is `aws_acm_certificate` configured with `lifecycle { create_before_destroy = true }`?**  
   CloudFront cannot detach an in-use ACM certificate before a replacement exists; `create_before_destroy` prevents downtime during certificate renewal/replacement.
25. **What is the difference between CodePipeline V1 and V2 billing for this project?**  
   V1 costs \$1.00/active pipeline/month; V2 includes 100 free action execution minutes/month and charges \$0.002/minute thereafter, making low-volume academic runs near \$0.00.
26. **Why did `aws support describe-cases` return `SubscriptionRequiredException`?**  
   AWS Support API (`support:DescribeCases`) requires Business/Enterprise Support; Basic Support accounts view case updates in the AWS Support Console or email.
27. **Why should a stale `.tfplan` file never be reused after a partial `terraform apply`?**  
   State has changed since the plan was created; Terraform rejects or invalidates stale plans, so you must generate a fresh `terraform plan` against current state.
28. **How do you verify S3 privacy once CloudFront is deployed?**  
   `aws s3api get-public-access-block` shows all `true`, `curl -I https://<bucket>.s3.us-east-1.amazonaws.com/index.html` returns `403`, and `curl -I https://<cf-domain>/` returns `200`.
29. **Why is `terraform/backend.tf` gitignored while `terraform/backend.tf.example` is committed?**  
   `backend.tf` holds account-specific state bucket names (`382767785200`), while `backend.tf.example` documents the pattern safely for anyone cloning the repo.
30. **What is the exact cleanup order after the viva?**  
   Run `terraform -chdir=terraform destroy` (deletes main resources & empties `force_destroy = true` buckets), then empty `uc11-terraform-state-382767785200` (including object versions/delete markers) and run `terraform -chdir=terraform/bootstrap destroy`.
