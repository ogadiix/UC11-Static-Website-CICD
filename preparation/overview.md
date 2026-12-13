# UC11 — Technical Reference & Architecture Overview

## 1. Project Snapshot

- **Project Name**: UC11 — Static Website CI/CD with Amazon S3, CloudFront, and Multi-Environment Deployment
- **Academic Context**: IT317E DevOps Engineering, B.Tech Information Technology
- **Repository**: `https://github.com/ogadiix/UC11-Static-Website-CICD`
- **Inspected Branch & Commit**: `chore/final-security-docs-audit` at `9fadd6a` (working tree has untracked `Preparation.md`; `develop` and `main` are at `78de976`)
- **Maturity**: Working static frontend + local quality/security gates + Terraform remote-state bootstrap + 7-stage AWS CodePipeline (live through Staging S3 deployment & `ManualApproval`); CloudFront distributions and Production promotion remain pending external AWS account verification.
- **One-Line Description**: Automated, Terraform-provisioned, multi-environment CI/CD pipeline delivering a Vite-minified static department portal to private S3 origins with an intended CloudFront Origin Access Control (OAC) HTTPS edge layer.

---

## 2. Executive Summary

UC11 replaces manual static-site uploads and public S3 website hosting with an automated, Infrastructure-as-Code (IaC) delivery pipeline in AWS `us-east-1`. The sample workload is a responsive, eight-section College Department of Information Technology portal built with HTML5, CSS3, ES-module JavaScript, and Vite, compiled into a minified `dist/` bundle.

In the target architecture, every push to `develop` triggers a single seven-stage AWS CodePipeline V2 workflow via OAuth-based AWS CodeConnections. CodeBuild runs dependency installation, linting, high-severity vulnerability auditing, Vite minification, and artifact verification to emit one immutable `BuildArtifact`. That single artifact is deployed to a private Staging S3 bucket, invalidated at Staging CloudFront, paused at a human `ManualApproval` gate, and then promoted unchanged to a private Production S3 bucket followed by Production CloudFront invalidation.

Key engineering strengths include strict separation of Staging and Production storage/delivery resources, least-privilege IAM roles, native S3 Terraform state locking (`use_lockfile = true`), and graceful feature-gating (`enable_cloudfront`) that allowed provisioning and verifying the pipeline while AWS CloudFront account verification (Support Case `179716521100392`) remained pending. Key current limitations are that CloudFront distributions, OAC bucket policies, live HTTPS URLs, real cache invalidations, Production deployment, and custom-domain ACM certificates (`enable_custom_domain = false`) are not yet live in AWS.

---

## 3. Problem Statement and Objectives

- **Eliminate manual deployment & configuration drift**: Replace console uploads with Git-triggered CodePipeline + Terraform IaC.
- **Prevent accidental public S3 exposure**: Enforce S3 Block Public Access on all buckets and use CloudFront OAC (SigV4) against S3 REST origins in the target design.
- **Maintain environment parity**: Promote one immutable `BuildArtifact` from Staging to Production rather than rebuilding per environment.
- **Enforce automated quality & security gates**: Block broken builds or high/critical npm vulnerabilities before any deployment stage runs.
- **Avoid stale edge caches**: Automate CloudFront `/*` cache invalidations after each S3 deployment when distributions are enabled.
- **Ensure repeatable, teardown-safe infrastructure**: Manage all resources via modular Terraform and a protected, separately bootstrapped S3 state bucket.

---

## 4. Users and Workload

- **Website Audience (End Users)**: Prospective/current students, faculty, and academic reviewers browsing department programs, faculty directory, courses, labs, research, events, and contact information over HTTPS.
- **DevOps / Platform Operators**: Engineers/students pushing commits to `develop`, inspecting CodeBuild CloudWatch logs, verifying Staging, approving/rejecting `ManualApproval` in CodePipeline, and managing Terraform state/teardown.
- **Workload Profile**: 100% static client-side web assets (`index.html`, hashed JS/CSS, SVG graphics) — no backend API, no database, no server-side sessions, and no VPC compute.

---

## 5. Application Feature Breakdown

- **Eight Sections (`website/index.html`)**:
  1. `#home` (Hero, mission, static stats) — statically authored HTML.
  2. `#about` (Vision, mission, industry integration) — statically authored HTML.
  3. `#faculty` (Filterable directory: `All`, `Cloud & DevOps`, `AI & Data Science`, `Cybersecurity`) — dynamically rendered from `FACULTY_DATA` in `website/js/data.js`.
  4. `#courses` (Filterable tracks: `All`, `Core`, `Cloud & DevOps`, `AI & Security`) — dynamically rendered from `COURSES_DATA`.
  5. `#labs` (4 computing labs) — dynamically rendered from `LABS_DATA`.
  6. `#research` (3 applied research clusters) — dynamically rendered from `RESEARCH_DATA`.
  7. `#events` (Notice board) — dynamically rendered from `EVENTS_DATA`.
  8. `#contact` (Office details + client-side validated static inquiry form) — statically authored HTML + JS validation in `website/js/main.js`.
- **Environment Banner & Build Metadata**: Top utility bar (`#env-bar`, `#env-badge`) and footer deployment card (`#footer-env`, `#footer-version`, `#footer-commit`, `#footer-time`) driven by `website/js/config.js`.
- **Accessibility**: `lang="en"`, `.skip-link` to `#main-content`, semantic `<header>`/`<nav>`/`<main>`/`<section>`/`<footer>`, `aria-expanded` mobile toggle, `aria-live="polite"` filter/form regions, `:focus-visible` outlines.
- **Trust Boundary Note (`innerHTML`)**: `website/js/main.js` renders cards using template literals into `.innerHTML` from local static arrays (`website/js/data.js`). Because all data is compile-time static, there is no untrusted input vector today; if a CMS or API were added later, rendering would need `textContent` / DOM node creation or HTML sanitization to prevent XSS.

---

## 6. Technology Stack

| Technology | Role | Repository Evidence | Fit Rationale | Trade-off |
| :--- | :--- | :--- | :--- | :--- |
| **HTML5 / CSS3 / ES Modules** | Static frontend UI & client interactivity | `website/index.html`, `website/css/styles.css`, `website/js/*.js` | Zero runtime framework overhead; fast load | Manual DOM updates vs. reactive framework |
| **Vite (`^6.2.0`)** | Bundling, asset hashing, JS/CSS/HTML minification | `package.json`, `vite.config.js` | Fast builds (`~55–150 ms`), `esbuild` minification | Requires Node.js build step in CI |
| **Terraform (`>= 1.6.0`, AWS `~> 5.0`)** | Declarative IaC & state management | `terraform/*.tf`, `terraform/bootstrap/main.tf` | Reproducible multi-env infra + native S3 lockfile | Requires separate state bootstrap |
| **Amazon S3** | Private origin storage, artifacts, TF state | `terraform/storage.tf`, `terraform/bootstrap/main.tf` | Durable, low-cost, native versioning/SSE-S3 | Static content only |
| **Amazon CloudFront + OAC** | Target HTTPS edge CDN + SigV4 origin auth | `terraform/cloudfront.tf` | Global caching, HTTPS enforcement, private S3 | Account verification gate (`Case 179716521100392`) |
| **AWS CodePipeline V2 & CodeBuild** | 7-stage CI/CD orchestration & build/invalidation | `terraform/pipeline.tf`, `buildspec.yml` | Managed serverless CI/CD, pay-per-minute V2 | CodeBuild `CODEPIPELINE` projects can't run standalone |
| **AWS CodeConnections** | GitHub OAuth source integration | `terraform/pipeline.tf` | No long-lived PATs in repo | Requires one-time Console OAuth handshake |
| **Amazon CloudWatch** | Build logs, alarms, dashboard | `terraform/monitoring.tf` | Native CodeBuild/CloudFront telemetry | Cross-service correlation is basic |

---

## 7. Repository Map

| Path | Purpose |
| :--- | :--- |
| `website/` | Static College IT Department HTML, CSS, JS (`config.js`, `data.js`, `main.js`), and SVG assets |
| `scripts/` | `lint-site.mjs` (HTML/a11y/secret checks), `test-site.mjs` (source & `dist/` checks), `invalidate-cloudfront.sh`, `verify-deployment.sh` |
| `terraform/` | Root IaC stack (`main.tf`, `variables.tf`, `outputs.tf`, `storage.tf`, `cloudfront.tf`, `certificate-dns.tf`, `iam.tf`, `pipeline.tf`, `monitoring.tf`, `backend.tf.example`) |
| `terraform/bootstrap/` | Standalone Terraform config to create the remote S3 state bucket |
| `terraform/environments/` | `staging.tfvars` and `production.tfvars` |
| `docs/` | Architecture, cost estimate, security, runbook, reliability test plan, evidence checklist, viva guides |
| `buildspec.yml` | CodeBuild install, `lint`, `npm audit`, Vite build, `test`, and `dist/` artifact spec |
| `package.json` / `vite.config.js` | npm scripts (`dev`, `build`, `build:staging`, `build:production`, `preview`, `lint`, `test`) and Vite minification config |

---

## 8. High-Level Architecture

1. **Developer / Source Layer**: Commits pushed to `develop` on GitHub trigger AWS CodePipeline V2 via AWS CodeConnections (`uc11-github-conn`).
2. **Orchestration & Build Layer**: CodePipeline emits `SourceArtifact` into an encrypted S3 artifact bucket; CodeBuild (`uc11-static-website-cicd-build`) validates, audits, and minifies `website/` into `BuildArtifact`.
3. **Storage & Delivery Layer**: `BuildArtifact` is deployed to a private Staging S3 bucket; once `enable_cloudfront = true`, Staging CloudFront (via OAC SigV4) serves it over HTTPS and is invalidated. After human `ManualApproval`, the **same** `BuildArtifact` is deployed to Production S3 and invalidated at Production CloudFront.
4. **Security & Operations Layer**: Least-privilege IAM roles (`codepipeline`, `codebuild`), CloudWatch log groups (14-day retention), `codebuild-failure` alarm, optional `production-5xx` alarm, dashboard, and Terraform S3 remote state with native lockfile.

---

## 9. Required Architecture Diagrams

### Diagram A — Target Logical Architecture

```mermaid
flowchart LR
  Dev["Developer (git push develop)"] --> GH["GitHub Repository"]
  GH -->|CodeConnections OAuth| CP["AWS CodePipeline V2 (us-east-1)"]

  subgraph CICD["CI/CD & Artifacts (us-east-1)"]
    CP --> S1["1. Source"]
    S1 --> S2["2. Build (CodeBuild)"]
    S2 --> ART["S3 Artifact Bucket (BuildArtifact)"]
    ART --> S3["3. StagingDeploy"]
    S3 --> S4["4. StagingInvalidation"]
    S4 --> S5["5. ManualApproval"]
    S5 --> S6["6. ProductionDeploy (Same Artifact)"]
    S6 --> S7["7. ProductionInvalidation"]
  end

  S3 --> S3S["Private Staging S3"]
  S6 --> S3P["Private Production S3"]
  S3S -->|OAC SigV4| CFS["Staging CloudFront (HTTPS TLSv1.2_2021)"]
  S3P -->|OAC SigV4| CFP["Production CloudFront (HTTPS TLSv1.2_2021)"]

  S2 -.-> CW["CloudWatch Logs, Alarms & Dashboard"]
  TF["Terraform (us-east-1) + S3 State Bucket"] -.-> CICD
```
*Explanation*: Shows the complete designed UC11 target architecture in `us-east-1`, including private S3 REST origins, OAC SigV4, seven pipeline stages, and CloudWatch observability. CloudFront distributions and their dependent policies/alarms are currently gated by `enable_cloudfront = false`.

### Diagram B — Current Observed Architecture (Fresh Read-Only Check: `2026-12-13T15:21:45Z`, `us-east-1`)

```mermaid
flowchart LR
  GH["GitHub (develop)"] -->|CodeConnections AVAILABLE| CP["CodePipeline V2 (Live)"]
  CP --> CB["CodeBuild Build (Live, Quota 15.0)"]
  CB --> ART["S3 Artifacts Bucket (Live)"]
  ART --> S3S["Private Staging S3 (Live, Deployed)"]
  S3S --> INV["StagingInvalidation (Live: TEMPORARY SKIP)"]
  INV --> MA["ManualApproval (InProgress)"]
  MA -.->|Gated| S3P["Private Production S3 (Live, Empty/Untouched)"]

  OAC["2 CloudFront OACs (Live)"] -.->|Pending Case 179716521100392| CF["CloudFront Distributions & Bucket Policies (PENDING - 0 Live)"]
  CF -.->|Pending| CW5["Production 5xx Alarm (PENDING)"]
  CB --> CW["CloudWatch Logs, Build Alarm & Dashboard (Live)"]
```
*Explanation*: Solid nodes represent resources verified live at `2026-12-13T15:21:45Z`. Dashed nodes represent CloudFront distributions (`0` live), S3 OAC bucket policies, real invalidations, and `production_5xx` alarm, which remain unprovisioned while `enable_cloudfront = false`.

### Diagram C — Seven-Stage CI/CD Sequence

```mermaid
sequenceDiagram
  participant Dev as Developer
  participant GH as GitHub (develop)
  participant CP as CodePipeline V2
  participant CB as CodeBuild (Build)
  participant S3A as S3 Artifacts
  participant S3S as Staging S3
  participant CBINV as CodeBuild (Invalidate)
  participant Human as Reviewer

  Dev->>GH: git push (develop)
  GH->>CP: CodeConnections event
  CP->>S3A: Stage 1 Source -> SourceArtifact
  CP->>CB: Stage 2 Build (npm ci, lint, audit, vite build, test)
  CB->>S3A: Upload BuildArtifact (dist/)
  CP->>S3S: Stage 3 StagingDeploy (BuildArtifact)
  CP->>CBINV: Stage 4 StagingInvalidation (DISTRIBUTION_ID)
  Note over CBINV: If PENDING_CLOUDFRONT_VERIFICATION -> TEMPORARY SKIP; else create-invalidation
  CP->>Human: Stage 5 ManualApproval (Pause)
  Human-->>CP: Approve (only after verification)
  CP->>S3A: Stage 6 ProductionDeploy (Same BuildArtifact -> Prod S3)
  CP->>CBINV: Stage 7 ProductionInvalidation (Prod DISTRIBUTION_ID)
```
*Explanation*: Traces the exact seven-stage CodePipeline flow, highlighting `SourceArtifact` vs `BuildArtifact`, conditional invalidation behavior, and the `ManualApproval` gate.

### Diagram D — Runtime Request Path & Environment Selection

```mermaid
flowchart LR
  Browser["User Browser"] -->|HTTPS (Target - PENDING)| CF["CloudFront Edge (TLSv1.2_2021)"]
  CF -->|OAC SigV4 (Target - PENDING)| S3["Private S3 REST Origin"]
  S3 --> Assets["index.html + Hashed JS/CSS"]

  Assets --> Config["website/js/config.js"]
  Config -->|1. ?env=staging / ?env=production| Env["UI Badge & Banner"]
  Config -->|2. STAGING_HOSTS / PRODUCTION_HOSTS (Currently [])| Env
  Config -->|3. Fallback VITE_APP_ENV (Default: STAGING)| Env
```
*Explanation*: Shows the intended CloudFront-to-S3 request path (currently unavailable publicly until CloudFront is provisioned) and the exact client-side precedence in `website/js/config.js` that allows one `BuildArtifact` to render environment-specific badges.

### Diagram E — Terraform Bootstrap & Root State Control Plane

```mermaid
flowchart TB
  Boot["terraform/bootstrap/main.tf"] -->|Creates Protected Bucket (force_destroy=false)| StateBucket["S3 Remote State Bucket (AES256, Versioning)"]
  Root["terraform/ (Root Stack)"] -->|backend s3 (uc11/terraform.tfstate, use_lockfile=true)| StateBucket
  Root -->|Manages| AppInfra["S3 (Staging/Prod/Artifacts), OACs, IAM, CodePipeline, CodeBuild, CW"]
  Root -.->|enable_cloudfront = true| CFInfra["CloudFront Distributions, Bucket Policies, Prod 5xx Alarm"]
```
*Explanation*: Illustrates why `terraform/bootstrap/` must run first to create the state bucket, how the root stack locks and stores `uc11/terraform.tfstate`, and why the state bucket must be preserved until root infrastructure is destroyed and the backend is migrated off S3.

---

## 10. End-to-End Workflows

- **Source-to-Build**: GitHub `develop` push → `CodeStarSourceConnection` → `SourceArtifact` → CodeBuild (`npm ci`, `npm run lint`, `npm audit --audit-level=high`, `npm run build`, `npm test`) → `BuildArtifact`.
- **Staging Release**: `StagingDeploy` extracts `BuildArtifact` to `uc11-static-website-cicd-staging-<ACCOUNT_ID>` → `StagingInvalidation` runs (`TEMPORARY SKIP` while `enable_cloudfront = false`).
- **Manual Approval & Production Promotion**: Pipeline pauses at `ManualApproval` (`Approve_Production_Release`). Upon human approval, `ProductionDeploy` extracts the **identical `BuildArtifact`** to Production S3, followed by `ProductionInvalidation`.
- **Failure & Rollback**: Any non-zero exit in `Build` halts the pipeline before `StagingDeploy` and triggers `codebuild-failure` alarm. Rollback restores prior S3 object versions (plus hashed `assets/` from `BuildArtifact`) and invalidates CloudFront once enabled.

---

## 11. Terraform and Infrastructure Design

- **Single `us-east-1` Provider**: `terraform/main.tf` uses one `aws` provider (`var.aws_region = "us-east-1"`), removing the need for a secondary ACM provider alias.
- **Feature Flags (`terraform/variables.tf`)**:
  - `enable_cloudfront = false` (gates `aws_cloudfront_distribution.{staging,production}`, `aws_s3_bucket_policy.{staging,production}`, `aws_cloudwatch_metric_alarm.production_5xx`, CloudFront dashboard widgets, and the CloudFront invalidation IAM statement).
  - `enable_custom_domain = false` (gates `aws_acm_certificate.site` and Route 53 records in `certificate-dns.tf`).
  - `enable_sns_notifications = false` (gates SNS topic and email subscription in `monitoring.tf`).
- **State & Locking**: `terraform/backend.tf` (gitignored; template in `backend.tf.example`) uses S3 encryption and `use_lockfile = true`.
- **Important Distinction**: `terraform validate` only checks syntax/schema; it does not prove AWS resources exist or that an account has quota/verification to create them.

---

## 12. Build and Artifact Engineering

- **Vite (`vite.config.js`)**: `root: website/`, `outDir: dist/`, `minify: 'esbuild'`, `cssMinify: 'esbuild'`, and custom `minifyHtmlPlugin()` stripping comments/whitespace.
- **`buildspec.yml` Discrepancy (Verified in Code)**: `buildspec.yml` specifies `runtime-versions: nodejs: 22`, whereas `README.md` lists `Node.js (v24+)` for local development. Both run Vite 6 cleanly, but the runtime versions differ between local docs and CodeBuild.
- **Test Behavior (`scripts/test-site.mjs`)**: Always asserts `website/{index.html,js/config.js,js/main.js,css/styles.css}` exist; only asserts `dist/index.html` and minified `dist/assets/*.{js,css}` when `dist/` already exists.

---

## 13. Security Review

- **Implemented & Live**:
  - All 4 S3 Block Public Access flags = `true` and `AES256` encryption on all buckets.
  - Least-privilege IAM roles (`codepipeline`, `codebuild`) scoped to exact bucket/project/log-group/connection ARNs.
  - OAuth-based CodeConnections (zero PATs or AWS keys in Git); `lint-site.mjs` scans for `AKIA...` and `aws_secret_access_key`; `.gitignore` excludes `.env*`, `*.tfstate*`, `*.tfplan`, `terraform/backend.tf`.
  - Strict `npm audit --audit-level=high` build gate in `buildspec.yml`.
- **Configured in Code, Not Yet Live (`enable_cloudfront = false`)**:
  - CloudFront `redirect-to-https` and `TLSv1.2_2021` viewer policy.
  - S3 bucket policies (`AllowCloudFront...OAC` + `DenyInsecureTransport`) — note `DenyInsecureTransport` is inside the conditional `staging_bucket_policy` / `production_bucket_policy` in `storage.tf`, so it is not attached while `enable_cloudfront = false`.
- **Hardening Priorities**: Attach `DenyInsecureTransport` unconditionally even when `enable_cloudfront = false`, enable CloudFront access logs if needed for production auditability, and sanitize/avoid `innerHTML` if dynamic untrusted data is ever introduced.

---

## 14. Reliability and Failure Handling

| Failure Point | Expected Pipeline Behavior | Impact | Detection | Recovery | Verification Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **CodeConnections unavailable (`PENDING`)** | `Source` fails immediately | No build/deploy | CodePipeline `Source` error | Complete OAuth in AWS Console | Verified (`uc11-github-conn` now `AVAILABLE`) |
| **CodeBuild quota = `0`** | `Build` fails with `AccountLimitExceededException` | No build/deploy | CodePipeline `Build` error | Request Service Quotas increase (`L-9D07B6EF`) | **Verified live** (historically failed at `0`, resolved at `15.0`) |
| **Lint / `npm audit` / test / build failure** | `Build` exits non-zero; pipeline halts | Staging & Prod untouched | CloudWatch logs + `codebuild-failure` alarm | Fix code on branch / revert | Verified locally (`lint`/`test` scripts); AWS failure runbook ready |
| **Staging S3 deploy failure** | `StagingDeploy` fails | Production untouched | CodePipeline stage error | Check IAM/bucket policy & retry | Not triggered (Staging deploys succeeded) |
| **CloudFront absent (`enable_cloudfront = false`)** | `StagingInvalidation` logs `TEMPORARY SKIP` | No edge CDN / no real invalidation | CodeBuild invalidation log | Wait for Case `179716521100392`, enable flag | **Verified live** (`f400a223`, `6a764f3b`) |
| **Human rejects `ManualApproval`** | Pipeline stops at Stage 5 | Production unchanged | CodePipeline execution status | Fix Staging & re-run | Verified at `ManualApproval` pause (`InProgress`) |
| **Production S3 deploy failure** | `ProductionDeploy` fails | Partial/old prod objects | CodePipeline stage error | Restore prior `BuildArtifact` / `VersionId`s | Not triggered (Prod not approved) |
| **CloudFront OAC / `SourceArn` mismatch** | CloudFront returns `403` to viewers | Site unreachable | `4xxErrorRate` / `curl` check | Fix `AWS:SourceArn` in `storage.tf` | Designed in code; not live |
| **Invalidation failure / stale cache** | Users see stale `index.html` | Stale UI until TTL | `verify-deployment.sh` / browser check | Re-run `invalidate-cloudfront.sh` | Script syntax checked; live run pending |
| **Terraform backend/state lock conflict** | Concurrent `plan`/`apply` blocked | Safe serialization | S3 `.tflock` error | Wait for active run; never force-unlock lightly | Native lockfile verified during `plan`/`apply` |

---

## 15. Monitoring and Operations

- **Live Now**: `/aws/codebuild/uc11-static-website-cicd-build` & `...-invalidate` (14-day retention), `uc11-static-website-cicd-codebuild-failure` alarm (`FailedBuilds >= 1`), `uc11-static-website-cicd-dashboard` (CodeBuild widget).
- **Pending CloudFront**: `uc11-static-website-cicd-production-5xx` alarm (`5xxErrorRate > 1%`) and CloudFront Requests/4xx/5xx dashboard widgets.
- **Gaps & Recommendations**: `codebuild-failure` only detects CodeBuild failures (not `Source` or `S3` deploy failures); `enable_sns_notifications` defaults to `false` so alarms have no active routing. Recommended future additions: EventBridge rule for CodePipeline state changes (`FAILED`), SNS alerting, and synthetic URL health checks.

---

## 16. Performance, Scalability, and Cost

- **Why Serverless Static**: S3 + CloudFront scales automatically without managing EC2, VPC/NAT, or databases.
- **Cost Drivers**: CodePipeline V2 action execution minutes (100 free/mo, then \$0.002/min), CodeBuild `BUILD_GENERAL1_SMALL` minutes (100 free/mo), S3 storage/versions (30-day noncurrent lifecycle), CloudFront egress/requests (`PriceClass_100`), CloudFront invalidations (1,000 paths/mo free), CloudWatch logs/alarms, and optional SNS. Historical `docs/cost-estimate.md` estimate of **\$0.00–\$0.40/month** is a low-traffic academic estimate, not a billing guarantee.
- **Scaling Limits**: `ManualApproval` serializes Production releases; `SUPERSEDED` mode overtakes queued runs; `STAGING_HOSTS`/`PRODUCTION_HOSTS` are currently empty arrays (`[]`), meaning default `*.cloudfront.net` URLs would fall back to `STAGING` unless populated after CloudFront creation or overridden with `?env=production`.

---

## 17. Testing and Quality Strategy

- **Verified Locally**: `npm run lint` (8 section IDs, `lang="en"`, skip link, secret regex), `npm test` (source + `dist/` minification), `npm run build` (`vite build`), `npm audit --audit-level=high`, `terraform fmt -check`, `terraform validate`.
- **Verified in AWS**: CodeBuild `build` and `invalidate` (`TEMPORARY SKIP`), Staging S3 deployment (`f400a223`, `6a764f3b`).
- **Missing**: Automated browser E2E tests (Playwright/Cypress), live CloudFront HTTPS & S3 `403` verification, live Production promotion, and live rollback execution.

---

## 18. Engineering Decisions and Trade-offs

1. **Private S3 REST + OAC SigV4 (`terraform/cloudfront.tf`, `storage.tf`)**: Eliminates public S3 buckets; requires `enable_cloudfront` account verification.
2. **`enable_cloudfront` Feature Flag (`terraform/variables.tf`)**: Unblocked 29/34 resources & Staging CI/CD despite Case `179716521100392`; requires flipping to `true` later.
3. **One Immutable `BuildArtifact` (`terraform/pipeline.tf`, `website/js/config.js`)**: Guarantees Staging and Production run identical bytes; requires runtime host/query resolution for the environment banner.
4. **`ManualApproval` Gate (`terraform/pipeline.tf`)**: Prevents unreviewed Production changes; adds manual latency.
5. **Separate `terraform/bootstrap/` + Native S3 Lockfile (`terraform/bootstrap/main.tf`, `backend.tf.example`)**: Protects state without DynamoDB; requires manual bootstrap and careful teardown order.
6. **Vite Static Build (`vite.config.js`)**: Fast minification and hashed assets; requires full `BuildArtifact`/versioned restoration on rollback.
7. **Managed Serverless AWS / No VPC (`docs/architecture.md`)**: Minimal cost and complexity; unsuitable if server-side compute/DB is added later.
8. **S3 Versioning + 30d Lifecycle (`terraform/storage.tf`)**: Enables version recovery while capping old-version storage cost; not an automatic rollback.
9. **Automated `/*` Invalidation (`terraform/pipeline.tf`)**: Simple and clears `index.html`; invalidates all paths rather than targeted keys.

---

## 19. Current State: Verified vs. Pending (`2026-12-13T15:21:45Z`, `us-east-1`)

| Component | Status | Evidence / Confidence |
| :--- | :--- | :--- |
| Frontend 8-section app + lint/test/build/audit | **Verified in code & tests** | `website/`, `scripts/`, `package.json` |
| Terraform bootstrap state bucket | **Verified live in AWS** | `terraform/bootstrap/main.tf`, `uc11-terraform-state-<ACCOUNT_ID>` |
| S3 buckets (`staging`, `production`, `artifacts`) + Block Public Access | **Verified live in AWS** | `aws s3api`, `terraform/storage.tf` |
| 2 CloudFront OACs (`sigv4`) | **Verified live in AWS** | `aws cloudfront list-origin-access-controls` |
| CodeConnections (`uc11-github-conn`) | **Verified live in AWS (`AVAILABLE`)** | `aws codestar-connections get-connection` |
| CodeBuild (`L-9D07B6EF` quota = `15.0`) + 2 projects | **Verified live in AWS** | `aws service-quotas` (`2026-12-13T15:21:45Z`), `aws codebuild` |
| 7-Stage CodePipeline + Staging S3 deploy | **Verified live in AWS** | `aws codepipeline get-pipeline-state` (`2026-12-13T15:21:45Z`) |
| 2 CloudFront distributions + S3 OAC bucket policies | **Pending (0 live)** | `aws cloudfront list-distributions` (`None`) at `2026-12-13T15:21:45Z` |
| `production_5xx` alarm, live HTTPS URLs, real invalidations | **Pending** | Gated by `enable_cloudfront = false` (Case `179716521100392`) |
| Production deployment (`ProductionDeploy`) | **Pending (`None`)** | Gated by `ManualApproval` (`InProgress`) |
| Custom domain / ACM (`enable_custom_domain = false`) | **Not configured** | `terraform/certificate-dns.tf` |

---

## 20. Limitations and Technical Debt

- **High**: CloudFront distributions not yet provisioned (Case `179716521100392`); `STAGING_HOSTS`/`PRODUCTION_HOSTS` empty (`[]`). Acceptable for academic MVP with `TEMPORARY SKIP` transparency; must be completed for full production.
- **Medium**: No automated browser E2E tests, no SNS alert routing by default, `DenyInsecureTransport` gated on `enable_cloudfront`, Node 22 (CI) vs Node 24+ (README) version mismatch.
- **Low**: `innerHTML` rendering in `website/js/main.js` (safe for static data, refactor if dynamic data added).

---

## 21. Production Readiness Gap

Before real production traffic: (1) AWS Support Case `179716521100392` approval + `enable_cloudfront = true`, (2) populate `STAGING_HOSTS`/`PRODUCTION_HOSTS` or attach custom domain + `us-east-1` ACM (`enable_custom_domain = true`), (3) verify S3 `403` vs CloudFront `200`, (4) enable SNS/EventBridge pipeline failure alerts, (5) execute controlled build-failure and rollback drills, (6) unify Node runtime version between `README.md` and `buildspec.yml`.

---

## 22. Improvement Roadmap (Proposals Requiring Approval)

- **Immediate**: Merge `chore/final-security-docs-audit` PR into `develop`; once Case `179716521100392` clears, approve `terraform plan -var="enable_cloudfront=true"` + `apply`.
- **Near Term**: Populate `PRODUCTION_HOSTS` in `website/js/config.js`, verify live Staging/Production CloudFront URLs, run rollback drill, enable SNS alerts.
- **Medium Term**: Attach custom domain + ACM in `us-east-1`, move `DenyInsecureTransport` outside the `enable_cloudfront` guard, align Node 22/24 versions, add Playwright smoke tests.

---

## 23. Project Stories for Interviews (STAR Frameworks)

1. **Decoupling Blocked CloudFront via Feature Flag**: *Situation*: Account verification 403 blocked distributions. *Task*: Unblock CI/CD & Staging verification without weakening IAM. *Action*: Added `enable_cloudfront` flag + `dynamic` IAM block + `TEMPORARY SKIP` sentinel. *Result*: Provisioned 7-stage pipeline and verified Staging S3 while keeping Production gated.
2. **Fixing CodeBuild Multi-Command `exit 0` Bug**: *Situation*: `StagingInvalidation` failed (`exit 254`) after `exit 0`. *Task*: Prevent placeholder ID from reaching `aws cloudfront`. *Action*: Combined `if/else/fi` into one YAML `|` shell block with `set -e` (`da515f5`). *Result*: `StagingInvalidation` succeeded cleanly.
3. **Resolving CodeBuild `0.0` Concurrency Quota**: *Situation*: First build failed with `AccountLimitExceededException`. *Task*: Unblock Linux/Small builds without changing compute type. *Action*: Identified `L-9D07B6EF` via Service Quotas CLI and requested increase to `1`. *Result*: AWS raised quota to `15.0`.
4. **Immutable Artifact & Runtime Env Detection**: *Situation*: Needed identical Staging/Prod bytes. *Task*: Avoid rebuilding for Production. *Action*: `website/js/config.js` resolves `?env=`/hostnames at runtime. *Result*: Single `BuildArtifact` flows through Staging to Production.
5. **Protecting Remote Terraform State**: *Situation*: Runbook risked premature state bucket deletion. *Task*: Ensure safe teardown. *Action*: Required `plan -destroy` on root first, backend migration (`-migrate-state`), and `force_destroy = false` (`9fadd6a`). *Result*: Eliminated accidental state loss risk.

---

## 24. Facts, Inferences, Assumptions, and Owner Confirmations

- **Facts**: Checked-out branch `chore/final-security-docs-audit` (`9fadd6a`); `aws cloudfront list-distributions` = `None`, `L-9D07B6EF` = `15.0`, `ManualApproval` = `InProgress` at `2026-12-13T15:21:45Z`.
- **Inferences**: Flipping `enable_cloudfront = true` will provision the 2 distributions, 2 bucket policies, and `production_5xx` alarm once AWS Support clears Case `179716521100392`.
- **Assumptions**: Academic traffic stays within AWS Free Tier estimates (`docs/cost-estimate.md`).
- **Owner Confirmations Needed**: `[CONFIRM MY CONTRIBUTION]` for individual vs. team split; status of AWS Support Case `179716521100392`.

---

## 25. Quick Revision Sheet

- **7 Stages**: `Source` → `Build` → `StagingDeploy` → `StagingInvalidation` → `ManualApproval` → `ProductionDeploy` → `ProductionInvalidation`.
- **Key Services**: S3 (4 private buckets), CloudFront + OAC (SigV4), CodePipeline V2, CodeBuild, CodeConnections, IAM, CloudWatch, Terraform (`us-east-1`).
- **10 Key Terms**: OAC, SigV4, S3 REST Origin, Block Public Access, `BuildArtifact`, `ManualApproval`, `SUPERSEDED`, `use_lockfile = true`, `TLSv1.2_2021`, `TEMPORARY SKIP`.
