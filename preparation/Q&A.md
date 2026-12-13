# UC11 — Senior DevOps & Cloud Architecture Interview Q&A (20 Questions)

---

### 1. What problem does UC11 solve beyond simply hosting an HTML website?
- **What the Interviewer Is Testing**: Whether you understand release engineering, security boundaries, and repeatability vs. ad-hoc file uploads.
- **Strong Answer**: Uploading HTML manually to a public S3 bucket creates three failure modes: accidental public exposure, drift between what was tested and what is live, and stale CDN caches. UC11 solves this end-to-end by declaring all infrastructure in `terraform/`, isolating Staging and Production S3 buckets with Block Public Access (`terraform/storage.tf`), gating releases through a seven-stage `aws_codepipeline` (`terraform/pipeline.tf`) with `npm run lint`, `npm audit --audit-level=high`, and `npm test` (`buildspec.yml`), and requiring `ManualApproval` before promoting the identical `BuildArtifact` to Production. The trade-off is higher initial setup complexity than a single `aws s3 sync`, and the current limitation is that CloudFront delivery remains gated by `enable_cloudfront = false`. An alternative is GitHub Actions + S3 OIDC, which I would reconsider if the organization already standardized on GitHub-hosted runners rather than AWS-native CodePipeline.
- **Likely Follow-Up**: Why not just use GitHub Pages or Netlify for a static site?
- **Strong Follow-Up Direction**: Acknowledge GitHub Pages/Netlify are simpler for pure static hosting, then explain that UC11's objective is enterprise AWS governance: private origins, SigV4 OAC, IAM least privilege, CloudWatch telemetry, and Terraform state management.
- **Red Flags to Avoid**: Claiming UC11 is a full-stack backend app or claiming CloudFront URLs are already live.

---

### 2. Draw and explain the end-to-end AWS target architecture.
- **What the Interviewer Is Testing**: Mental model clarity across source, CI/CD, storage, edge delivery, IAM, and observability.
- **Strong Answer**: In `us-east-1`, a push to GitHub `develop` triggers `aws_codepipeline.uc11` via OAuth-based `aws_codestarconnections_connection.github` (`terraform/pipeline.tf`). Stage 1 (`Source`) writes `SourceArtifact` to `aws_s3_bucket.artifacts`. Stage 2 (`Build`) runs `buildspec.yml` in `aws_codebuild_project.build` to produce `BuildArtifact` (`dist/`). Stage 3 (`StagingDeploy`) extracts `BuildArtifact` into `aws_s3_bucket.staging`, and Stage 4 (`StagingInvalidation`) clears Staging CloudFront. Stage 5 (`ManualApproval`) pauses for human verification. Stage 6 (`ProductionDeploy`) deploys the **same** `BuildArtifact` to `aws_s3_bucket.production`, and Stage 7 (`ProductionInvalidation`) clears Production CloudFront. Both distributions (`terraform/cloudfront.tf`) front private S3 REST origins via OAC SigV4, while `terraform/monitoring.tf` sends CodeBuild logs and alarms to CloudWatch. Today, 29/34 resources are live while CloudFront distributions (`0` live) await Support Case `179716521100392`.
- **Likely Follow-Up**: Which parts of that diagram are global vs. regional?
- **Strong Follow-Up Direction**: S3, CodePipeline, CodeBuild, CodeConnections, ACM, and CloudWatch are in `us-east-1`; CloudFront and IAM are global services.
- **Red Flags to Avoid**: Drawing EC2, ALB, VPC/NAT, or RDS, or presenting CloudFront as currently live.

---

### 3. Why use a static site with S3/CloudFront rather than EC2, containers, or a backend service?
- **What the Interviewer Is Testing**: Right-sizing architecture to workload requirements and avoiding over-engineering.
- **Strong Answer**: Inspecting `website/index.html` and `website/js/data.js` confirms the College IT Department site has zero server-side state, zero database queries, and zero authentication. Hosting it on S3 + CloudFront eliminates OS patching, VPC/NAT Gateway costs, and always-on EC2/ECS compute, while scaling globally at edge POPs. The trade-off is that any future dynamic feature—like authenticated faculty portals or form persistence—cannot run in static S3 alone. The redesign trigger would be adding server-side APIs or user accounts, at which point we could add API Gateway + Lambda or containerized services behind CloudFront without changing the static asset path.
- **Likely Follow-Up**: How does the contact form in `website/index.html` work without a backend?
- **Strong Follow-Up Direction**: Explain that `setupContactForm()` in `website/js/main.js` performs client-side validation and displays a status message; it does not persist or email submissions.
- **Red Flags to Avoid**: Inventing a database, API Gateway, or Lambda function that isn't in the repo.

---

### 4. Why use private S3 REST origins with CloudFront OAC/SigV4 instead of public S3 website hosting?
- **What the Interviewer Is Testing**: Deep AWS storage/CDN security understanding.
- **Strong Answer**: Public S3 website endpoints (`s3-website-...`) require public bucket/object access, only support unencrypted HTTP between CloudFront and S3, and cannot validate SigV4 signatures. In `terraform/cloudfront.tf` and `terraform/storage.tf`, we instead use the S3 REST endpoint (`bucket_regional_domain_name`), enable all four `aws_s3_bucket_public_access_block` flags (`true`), and configure `aws_cloudfront_origin_access_control` with `signing_protocol = "sigv4"` and `signing_behavior = "always"`. In the target state (`enable_cloudfront = true`), each bucket policy allows `s3:GetObject` only from `cloudfront.amazonaws.com` when `AWS:SourceArn` matches its exact distribution ARN. The limitation today is that with `enable_cloudfront = false`, those OAC bucket policies are not yet attached, so end-to-end CloudFront-to-S3 access has not been tested live.
- **Likely Follow-Up**: What happens if someone hits the S3 object URL directly once OAC is active?
- **Strong Follow-Up Direction**: S3 returns `403 AccessDenied` because Block Public Access blocks anonymous reads and the bucket policy requires the CloudFront distribution's `SourceArn`.
- **Red Flags to Avoid**: Saying OAC makes S3 public or confusing OAC with legacy Origin Access Identity (OAI).

---

### 5. How does the seven-stage CodePipeline work, and what are the responsibilities of CodeBuild versus CodePipeline?
- **What the Interviewer Is Testing**: Separation of orchestration vs. execution in CI/CD.
- **Strong Answer**: In `terraform/pipeline.tf`, `aws_codepipeline.uc11` (`pipeline_type = "V2"`, `executionMode = "SUPERSEDED"`) is the **orchestrator**: it manages stage transitions, artifact handoff through `aws_s3_bucket.artifacts`, S3 deployment actions (`Deploy_To_Staging_S3`, `Deploy_To_Production_S3`), and the `ManualApproval` gate. `aws_codebuild_project.build` and `aws_codebuild_project.invalidate` are the **compute workers**: `build` executes `buildspec.yml` (`npm ci`, `lint`, `npm audit`, `npm run build`, `npm test`), and `invalidate` runs the conditional CloudFront invalidation shell block. The trade-off of `CODEPIPELINE`-typed CodeBuild projects is that they cannot be triggered standalone via `aws codebuild start-build` without CodePipeline supplying `SourceArtifact` (which we observed directly). If we needed multi-branch PR validation, we would add GitHub Actions or a separate CodeBuild webhook project.
- **Likely Follow-Up**: What does `executionMode = "SUPERSEDED"` do when two commits are pushed quickly?
- **Strong Follow-Up Direction**: Newer executions overtake older ones waiting at stages, preventing stale builds from queuing behind newer commits.
- **Red Flags to Avoid**: Claiming CodePipeline runs `npm run build` directly without CodeBuild.

---

### 6. Why promote one immutable `BuildArtifact` from Staging to Production rather than rebuild?
- **What the Interviewer Is Testing**: Artifact immutability and release integrity.
- **Strong Answer**: In `terraform/pipeline.tf`, `Build_And_Minify` outputs `BuildArtifact`, and both `Deploy_To_Staging_S3` and `Deploy_To_Production_S3` take `input_artifacts = ["BuildArtifact"]`. Rebuilding in Production could pull slightly different transitive npm packages or produce different asset hashes than what was verified in Staging. Promoting one immutable `BuildArtifact` guarantees byte-for-byte parity between Staging and Production. The trade-off is that environment-specific values cannot be baked into separate builds; instead, `website/js/config.js` resolves environment identity at runtime. A redesign trigger would be needing compile-time secrets or distinct backend API endpoints baked into the bundle, though static frontends should avoid secrets anyway.
- **Likely Follow-Up**: How do you know which commit produced a deployed `BuildArtifact`?
- **Strong Follow-Up Direction**: `buildspec.yml` exports `VITE_COMMIT_SHA="${CODEBUILD_RESOLVED_SOURCE_VERSION}"`, `VITE_BUILD_VERSION="1.0.${CODEBUILD_BUILD_NUMBER}"`, and `VITE_BUILD_TIMESTAMP` before `npm run build`, displaying them in the UI header/footer.
- **Red Flags to Avoid**: Claiming Production runs `vite build` again.

---

### 7. How does the environment banner/config distinguish Staging and Production, and what are its limitations?
- **What the Interviewer Is Testing**: Honest evaluation of runtime configuration in `website/js/config.js`.
- **Strong Answer**: `getEnvironmentConfig()` in `website/js/config.js` follows a three-step precedence: (1) explicit URL query parameter `?env=production` or `?env=staging`, (2) `PRODUCTION_HOSTS.includes(host) || host.startsWith('www.')` vs `STAGING_HOSTS.includes(host) || host.startsWith('staging.')`, and (3) fallback to `import.meta.env.VITE_APP_ENV`, defaulting safely to `'STAGING'`. Today, both `STAGING_HOSTS` and `PRODUCTION_HOSTS` are empty arrays (`[]`) because no CloudFront domains or custom domains have been provisioned yet. The limitation is that once default `*.cloudfront.net` distributions are created, both URLs would display `STAGING` unless `?env=production` is appended or `PRODUCTION_HOSTS` is populated with the real Production CloudFront hostname (or a custom `www.` domain is attached).
- **Likely Follow-Up**: Would populating `PRODUCTION_HOSTS` require rebuilding `BuildArtifact` once?
- **Strong Follow-Up Direction**: Yes—updating `website/js/config.js` with the newly provisioned Production CloudFront hostname requires one commit/build so the single immutable artifact knows both hostnames going forward.
- **Red Flags to Avoid**: Inventing a CloudFront hostname or pretending `PRODUCTION_HOSTS` is already populated.

---

### 8. How do Terraform root configuration, bootstrap stack, remote backend, versioning, and native locking fit together?
- **What the Interviewer Is Testing**: Terraform state lifecycle, concurrency safety, and blast-radius isolation.
- **Strong Answer**: `terraform/bootstrap/main.tf` is an isolated Terraform root that creates only `uc11-terraform-state-<ACCOUNT_ID>` with Block Public Access, `AES256` encryption, `Status = Enabled` versioning, and `force_destroy = false`. Once that bucket exists, the main stack (`terraform/`) configures `backend "s3"` (`terraform/backend.tf`, gitignored; template in `terraform/backend.tf.example`) with `key = "uc11/terraform.tfstate"`, `encrypt = true`, and `use_lockfile = true`. Native S3 locking creates a conditional `.tflock` object during `plan`/`apply`, preventing concurrent state corruption without needing a DynamoDB table. Note that we use one shared root state (`uc11/terraform.tfstate`) managing both Staging and Production resources via distinct resource blocks—not separate Terraform workspaces—so a redesign trigger for independent team ownership would be splitting Staging and Production into separate state keys or modules.
- **Likely Follow-Up**: How would you safely destroy everything after the exam?
- **Strong Follow-Up Direction**: First run `terraform -chdir=terraform plan -destroy` and apply after approval; verify AWS resources are gone; migrate/pull state locally (`init -migrate-state` after removing `backend.tf`); only then archive/empty and destroy `terraform/bootstrap/`.
- **Red Flags to Avoid**: Suggesting emptying the state bucket while `backend.tf` still uses it, or claiming separate workspaces are used.

---

### 9. What does `enable_cloudfront` gate, and how do you handle an external account-verification blocker without falsely claiming deployment completion?
- **What the Interviewer Is Testing**: Pragmatic engineering under external constraints and intellectual honesty.
- **Strong Answer**: When AWS returned `403 AccessDenied` on `CreateDistributionWithTags` (Support Case `179716521100392`), we added `variable "enable_cloudfront"` (`default = false` in `terraform/variables.tf`). It gates `aws_cloudfront_distribution.{staging,production}` (`terraform/cloudfront.tf`), `aws_s3_bucket_policy.{staging,production}` (`terraform/storage.tf`), the CloudFront invalidation IAM statement (`terraform/iam.tf`), `aws_cloudwatch_metric_alarm.production_5xx` and CloudFront dashboard widgets (`terraform/monitoring.tf`), and real `DISTRIBUTION_ID`s in `terraform/pipeline.tf` / `outputs.tf`. This let us provision 29/34 resources and verify Staging S3 deployments without weakening IAM or faking CloudFront. We explicitly label the invalidation log `TEMPORARY SKIP` and mark CloudFront/Production `PENDING` across `README.md` and `docs/evidence/README.md`.
- **Likely Follow-Up**: Why didn't you just use `count` on `aws_cloudfront_origin_access_control` too?
- **Strong Follow-Up Direction**: OACs had already succeeded in AWS without hitting the distribution-creation verification gate, so keeping them outside `enable_cloudfront` preserved existing state with zero replacement.
- **Red Flags to Avoid**: Saying `enable_cloudfront = false` means the project is 100% live in production.

---

### 10. What happens when CodeBuild quota is exhausted or a build fails?
- **What the Interviewer Is Testing**: Real operational troubleshooting and failure isolation.
- **Strong Answer**: Earlier in this project, CodeBuild failed at `Build_And_Minify` with `AccountLimitExceededException` because quota `L-9D07B6EF` (`Linux/Small` concurrent builds) was `0.0`. We diagnosed it via `aws service-quotas list-service-quotas`, requested an increase to `1`, and AWS later raised it to `15.0` (confirmed `2026-12-13T15:21:45Z`). When a build fails—whether from quota exhaustion, `npm run lint`, `npm audit --audit-level=high`, `vite build`, or `npm test`—CodePipeline halts at Stage 2 (`Build`), neither Staging nor Production S3 is modified, logs go to `/aws/codebuild/uc11-static-website-cicd-build`, and `uc11-static-website-cicd-codebuild-failure` (`FailedBuilds >= 1`) triggers. The gap today is that `enable_sns_notifications` defaults to `false`, so alarm notifications are not routed to email/Slack yet.
- **Likely Follow-Up**: How would you test build-failure handling safely without breaking `develop`?
- **Strong Follow-Up Direction**: Follow `docs/reliability-test-plan.md`: test locally or on an isolated non-production branch/pipeline (`test/build-failure`), never push broken commits to `develop` or `main`.
- **Red Flags to Avoid**: Retrying failed builds repeatedly while quota is `0`, or pushing broken code to `develop`.

---

### 11. Why is there a manual Production approval stage? What should be verified before approval?
- **What the Interviewer Is Testing**: Release governance and operator discipline.
- **Strong Answer**: In `terraform/pipeline.tf`, Stage 5 (`ManualApproval` — `Approve_Production_Release`) separates automated Staging verification from Production release. Because CodePipeline itself does not run browser E2E checks, `ManualApproval` prevents unverified UI regressions or broken assets from reaching Production automatically. Before clicking **Approve**, an operator should verify: (1) `Build` logs show `Lint passed`, `0 vulnerabilities`, and `Tests passed`; (2) `StagingDeploy` (and `StagingInvalidation` once live) succeeded; (3) the Staging site renders all eight sections, `STAGING` badge, and expected `Build Version` / `Commit SHA` cleanly without console errors; and (4) if `ManualApproval` is rejected, the pipeline stops cleanly with Production unchanged.
- **Likely Follow-Up**: When would you replace `ManualApproval` with automated promotion?
- **Strong Follow-Up Direction**: Once we add automated Playwright/synthetic smoke tests and canary/rollback automation, low-risk static updates could auto-promote while keeping manual approval for major releases.
- **Red Flags to Avoid**: Saying `ManualApproval` itself tests the website.

---

### 12. What does CloudFront invalidation do, and why is `TEMPORARY SKIP` not a successful invalidation?
- **What the Interviewer Is Testing**: CDN caching mechanics and honest reporting.
- **Strong Answer**: CloudFront edge locations cache S3 objects (`CachingOptimized` policy in `terraform/cloudfront.tf`). When S3 objects are overwritten, edge POPs serve cached `index.html` until TTL expiry unless invalidated via `aws cloudfront create-invalidation --paths "/*"`. Invalidation does **not** rebuild or deploy the app—it only purges edge caches. In `terraform/pipeline.tf`, `uc11-static-website-cicd-invalidate` checks `if [ "$DISTRIBUTION_ID" = "PENDING_CLOUDFRONT_VERIFICATION" ]`; when true, it prints `TEMPORARY SKIP` and exits `0` without calling CloudFront. That keeps the seven-stage pipeline runnable while distributions are pending, but it is explicitly **not** a live invalidation—edge cache purging is unverified until `enable_cloudfront = true`.
- **Likely Follow-Up**: Why did you need `set -e` and a single `if/else/fi` block in `pipeline.tf`?
- **Strong Follow-Up Direction**: In CodeBuild `commands:`, separate list items run in separate command steps, so `exit 0` in item 1 didn't stop item 2 (`aws cloudfront create-invalidation`), causing `exit status 254` in execution `018b6193`. Combining them into one YAML `|` block fixed it (`da515f5`).
- **Red Flags to Avoid**: Reporting `StagingInvalidation: Succeeded` as proof that CloudFront cache was cleared.

---

### 13. How would you design safe rollback for a Vite site with hashed JS/CSS assets and S3 versioning?
- **What the Interviewer Is Testing**: Understanding why S3 versioning alone is insufficient for bundled frontends.
- **Strong Answer**: Vite outputs `index.html` referencing content-hashed bundles like `dist/assets/main-<hash>.js` and `.css`. S3 versioning (`Status = Enabled` in `terraform/storage.tf`) retains prior `VersionId`s of `index.html` and hashed assets, **but S3 always serves `IsLatest = True`**, so versioning alone is not an automatic rollback. Restoring only `index.html` could break if older hashed assets were deleted. Safe rollback (`docs/deployment-runbook.md`) means either: (1) restoring the complete prior `BuildArtifact` zip from `uc11-static-website-cicd-artifacts-<ACCOUNT_ID>` (or re-deploying the known-good commit) so `index.html` and its exact hashed assets match, or (2) copying the prior `index.html` `VersionId` as latest (`aws s3api copy-object`) since non-deleting S3 deploy retains prior hashed JS/CSS files—followed by `aws cloudfront create-invalidation --paths "/*"`.
- **Likely Follow-Up**: How long are old versions kept?
- **Strong Follow-Up Direction**: `aws_s3_bucket_lifecycle_configuration.this` in `terraform/storage.tf` expires noncurrent versions after 30 days (`noncurrent_days = 30`).
- **Red Flags to Avoid**: Claiming S3 versioning rolls back the website automatically.

---

### 14. Explain IAM least privilege for CodePipeline and CodeBuild. Which permissions should be scoped narrowly?
- **What the Interviewer Is Testing**: Concrete IAM policy scoping vs. `AdministratorAccess` / `*` shortcuts.
- **Strong Answer**: `terraform/iam.tf` defines two dedicated service roles with service-specific trust policies (`codepipeline.amazonaws.com` and `codebuild.amazonaws.com`). The CodePipeline role is scoped to: `codestar-connections:UseConnection` on `aws_codestarconnections_connection.github.arn`; `s3:GetObject/PutObject/...` on `artifacts` bucket; `s3:PutObject/DeleteObject/ListBucket` on `staging` and `production` buckets; and `codebuild:StartBuild/BatchGetBuilds` on only the two project ARNs. The CodeBuild role is scoped to: `logs:CreateLogGroup/CreateLogStream/PutLogEvents` on only the two `/aws/codebuild/...` log groups; `s3:GetObject/PutObject/...` on `artifacts` bucket; and—via a `dynamic "statement"` when `enable_cloudfront = true`—`cloudfront:CreateInvalidation/GetInvalidation` strictly on `[staging_cf.arn, production_cf.arn]`. Notice CodeBuild has **no** write access to Staging/Production S3 and no wildcard `*` on CloudFront.
- **Likely Follow-Up**: Why does CodePipeline have `s3:DeleteObject` on Staging/Production?
- **Strong Follow-Up Direction**: Standard CodePipeline S3 deploy action permission pattern; note that `S3` deploy with `Extract = true` overwrites keys without purging unreferenced old files unless managed separately.
- **Red Flags to Avoid**: Using `Resource = "*"` for CloudFront invalidation or S3 access.

---

### 15. Which controls protect the S3 buckets, artifacts, CloudFront origin, and transport? Which are currently live versus only configured?
- **What the Interviewer Is Testing**: Honest separation between live AWS security controls and pending Terraform definitions.
- **Strong Answer**: **Live in AWS today**: all 4 S3 buckets (`staging`, `production`, `artifacts`, `tf-state`) enforce all four `aws_s3_bucket_public_access_block` flags (`true`), `AES256` SSE-S3 encryption, and `Enabled` versioning; both OACs (`sigv4`, `always`) exist; GitHub integration uses OAuth CodeConnections with zero PATs/keys in Git; and `buildspec.yml` enforces `npm audit --audit-level=high` plus `scripts/lint-site.mjs` secret-pattern checks. **Configured in Terraform but NOT yet live (`enable_cloudfront = false`)**: CloudFront `redirect-to-https`, `TLSv1.2_2021` viewer policy, and `aws_s3_bucket_policy.{staging,production}` (which contain both `AllowCloudFront...OAC` and `DenyInsecureTransport` for `aws:SecureTransport = false`). Until `enable_cloudfront = true` is applied, the end-to-end CloudFront-to-S3 path and `403` direct-S3 vs `200` CloudFront checks remain unverified.
- **Likely Follow-Up**: Is there any gap in `storage.tf` while CloudFront is disabled?
- **Strong Follow-Up Direction**: Yes—`DenyInsecureTransport` is inside the conditional `staging_bucket_policy` / `production_bucket_policy`, so attaching `DenyInsecureTransport` unconditionally is a good hardening improvement.
- **Red Flags to Avoid**: Saying HTTPS redirect and OAC bucket policies are already active in AWS today.

---

### 16. What do the lint, npm audit, test script, and Vite build actually prove? What is not tested?
- **What the Interviewer Is Testing**: Precision about test coverage vs. false confidence.
- **Strong Answer**: `scripts/lint-site.mjs` checks that `website/index.html` contains the 11 required IDs (8 sections + `env-bar`, `env-badge`, `meta-version`), `lang="en"`, `skip-link`, and no `AKIA...` / `aws_secret_access_key` patterns in `website/`. `npm audit --audit-level=high` checks `package-lock.json` against the npm advisory database (`0 vulnerabilities` verified locally and in CodeBuild). `vite build` bundles and minifies HTML/CSS/JS into `dist/`. `scripts/test-site.mjs` verifies core source files exist and, when `dist/` exists, asserts `dist/index.html` > 500 bytes without `<!--` comments plus non-empty `.js`/`.css` assets. **What is NOT tested**: rendered browser layout, JS runtime DOM filtering, accessibility contrast/keyboard traps, link validity, or live CloudFront HTTP behavior.
- **Likely Follow-Up**: What is the first automated test you would add next?
- **Strong Follow-Up Direction**: A headless Playwright smoke test in CodeBuild `POST_BUILD` serving `dist/` (`vite preview`) to assert zero console errors, all 8 sections visible, and `?env=staging`/`?env=production` badge rendering.
- **Red Flags to Avoid**: Claiming `scripts/test-site.mjs` is a full browser E2E or accessibility test suite.

---

### 17. How would you monitor pipeline/build/deployment health and what is missing from CloudWatch today?
- **What the Interviewer Is Testing**: Observability maturity and awareness of blind spots.
- **Strong Answer**: `terraform/monitoring.tf` currently provides `/aws/codebuild/uc11-static-website-cicd-build` and `...-invalidate` log groups (14-day retention), `uc11-static-website-cicd-codebuild-failure` (`FailedBuilds >= 1`), and `uc11-static-website-cicd-dashboard` (CodeBuild `SucceededBuilds` vs `FailedBuilds`). When `enable_cloudfront = true`, it adds `uc11-static-website-cicd-production-5xx` (`5xxErrorRate > 1%`) and CloudFront `Requests` / `4xxErrorRate` / `5xxErrorRate` widgets. **What is missing today**: (1) `enable_sns_notifications` defaults to `false`, so alarms have no notification target; (2) no EventBridge rule alerts on CodePipeline `Source` or `S3` deploy failures; (3) no CloudFront access logs or synthetic uptime canary; and (4) no explicit SLI/SLO definitions.
- **Likely Follow-Up**: Why can't `production_5xx` alarm exist right now?
- **Strong Follow-Up Direction**: It requires `aws_cloudfront_distribution.production[0].id`, which is gated by `enable_cloudfront = false` while Case `179716521100392` is pending.
- **Red Flags to Avoid**: Claiming CloudFront 5xx metrics are already being collected.

---

### 18. What are the main scaling and cost drivers? What would break first at 10x usage or build frequency?
- **What the Interviewer Is Testing**: Realistic capacity, quota, and cost analysis.
- **Strong Answer**: For low academic traffic, `docs/cost-estimate.md` estimates **\$0.00–\$0.40/month** relying on CloudFront Always Free (1 TB/10M requests), CodeBuild (100 min/mo free), CodePipeline V2 (100 action min/mo free, then \$0.002/min), CloudWatch free tier, and 30-day S3 noncurrent-version lifecycle. At **10x web traffic**, S3 + CloudFront scale effortlessly, and **CloudFront egress/requests** become the primary cost driver once outside Free Tier. At **10x build/commit frequency**, **pipeline serialization at `ManualApproval`** and `SUPERSEDED` mode will overtake/drop rapid commits, **CodePipeline V2 action minutes** and **CodeBuild minutes** will drive CI cost, and **CloudFront invalidation paths** (1,000 free/mo, then \$0.005/path) will scale with deployments.
- **Likely Follow-Up**: Why not just cache-bust everything forever without invalidation?
- **Strong Follow-Up Direction**: Hashed JS/CSS assets cache forever, but `index.html` cannot be content-hashed and still needs invalidation or short `Cache-Control` TTLs.
- **Red Flags to Avoid**: Saying AWS resources are always 100% free or claiming `ManualApproval` scales to 100 deployments/day.

---

### 19. What are the most important limitations or technical-debt items before production readiness?
- **What the Interviewer Is Testing**: Objective self-critique and prioritization.
- **Strong Answer**: The top five gaps are: (1) **CloudFront distributions not yet provisioned** (Case `179716521100392`), leaving public HTTPS delivery, real invalidations, and S3 `403` vs CloudFront `200` unverified; (2) **Custom domain & ACM disabled** (`enable_custom_domain = false`), using default `*.cloudfront.net` endpoints initially; (3) **`STAGING_HOSTS` / `PRODUCTION_HOSTS` empty (`[]`)** in `website/js/config.js`, requiring `?env=production` or a post-apply update once distribution hostnames exist; (4) **No active alarm routing or pipeline-level failure alerts** (`enable_sns_notifications = false`, no EventBridge pipeline rule); and (5) **Node version mismatch** (`README.md` says `v24+` while `buildspec.yml` pins `nodejs: 22`) plus `DenyInsecureTransport` currently gated inside `enable_cloudfront`.
- **Likely Follow-Up**: Which of these is an external blocker vs. repository technical debt?
- **Strong Follow-Up Direction**: CloudFront verification (`179716521100392`) and domain ownership are external; `DenyInsecureTransport` placement, SNS/EventBridge alerting, Playwright tests, and Node version alignment are internal repo debt.
- **Red Flags to Avoid**: Saying there are zero limitations because `terraform validate` passed.

---

### 20. If you had another month, what would you improve first and how would you measure success?
- **What the Interviewer Is Testing**: Engineering roadmap, prioritization, and measurable outcomes.
- **Strong Answer**: **Week 1 (Complete & Verify Delivery)**: Flip `enable_cloudfront = true` after Case `179716521100392`, populate `PRODUCTION_HOSTS`, attach a custom domain + `us-east-1` ACM cert, and verify `403` direct S3 / `200` CloudFront HTTPS. *Success measure*: 100% pass on `scripts/verify-deployment.sh` for both Staging and Production. **Week 2 (Testing & Security Hardening)**: Add Playwright smoke tests in `buildspec.yml`, move `DenyInsecureTransport` out of the `enable_cloudfront` conditional, and align Node 22/24. *Success measure*: zero console/a11y errors in CI and 100% HTTPS bucket policy coverage. **Week 3–4 (Observability & DR Drills)**: Add EventBridge pipeline-failure alerts + SNS routing, CloudWatch synthetics, and execute controlled build-failure and rollback drills (`docs/reliability-test-plan.md`). *Success measure*: Mean Time to Detect < 2 min and verified Staging/Prod rollback < 5 min.
- **Likely Follow-Up**: How would you prevent `ManualApproval` from becoming a bottleneck as the team grows?
- **Strong Follow-Up Direction**: Add automated Playwright + synthetic gates in Staging so routine fixes auto-promote, reserving manual approval for major releases or Production hotfixes.
- **Red Flags to Avoid**: Proposing Kubernetes, microservices, or a database just to sound complex.
