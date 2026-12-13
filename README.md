# UC11 – Static Website CI/CD with S3, CloudFront & Multi-Environment

**Course**: IT317E DevOps Engineering (B.Tech III Year IT)  
**AWS Region**: US East (N. Virginia) (`us-east-1`)  
**Repository**: `https://github.com/ogadiix/UC11-Static-Website-CICD` (`develop` & `main` branches)

---

## 1. Problem Statement & Objectives

### Problem Statement
Static websites deployed via manual AWS Console uploads or public S3 website endpoints suffer from public bucket exposure, configuration drift between staging and production, stale CDN caches, and lack of automated quality/security gates.

### Objectives
1. Host a responsive, 8-section College IT Department static website on **private Amazon S3** buckets fronted by **Amazon CloudFront** with **Origin Access Control (OAC, SigV4)**.
2. Enforce **HTTPS** (`redirect-to-https`) with optional `us-east-1` **ACM** custom-domain support.
3. Implement a single **7-stage AWS CodePipeline** (`Source` → `Build` → `StagingDeploy` → `StagingInvalidation` → `ManualApproval` → `ProductionDeploy` → `ProductionInvalidation`).
4. Automate CloudFront cache invalidations after each S3 deployment.
5. Provision and manage both Staging and Production environments reproducibly using **Terraform** with remote S3 state and native locking.

---

## 2. Architecture & Well-Architected Rationale

```text
Developer (git push to develop)
  │
  ▼
GitHub (ogadiix/UC11-Static-Website-CICD)
  │  (AWS CodeConnections - OAuth)
  ▼
AWS CodePipeline V2 (us-east-1)
  ├── 1. Source                 (GitHub commit -> SourceArtifact)
  ├── 2. Build                  (CodeBuild: npm ci, lint, npm audit, vite build, test -> BuildArtifact)
  ├── 3. StagingDeploy          (Deploy BuildArtifact -> Private Staging S3)
  ├── 4. StagingInvalidation    (CodeBuild -> Staging CloudFront invalidation / temporary skip)
  ├── 5. ManualApproval         (Human inspects Staging before Production)
  ├── 6. ProductionDeploy       (Same immutable BuildArtifact -> Private Production S3)
  └── 7. ProductionInvalidation (CodeBuild -> Production CloudFront invalidation)
```

- **Why no VPC?** S3, CloudFront, CodePipeline, and CodeBuild are managed serverless services; adding a VPC with NAT Gateways and subnets would add cost and operational complexity with zero benefit.
- **Full Diagram & Well-Architected Mapping**: [docs/architecture.md](docs/architecture.md) and [docs/region-configuration.md](docs/region-configuration.md).

---

## 3. Technology Stack & AWS Services

- **Frontend**: HTML5, CSS3, ES Modules JavaScript, Vite (`dist/` minified bundle, `?env=staging` / `?env=production` environment indicator)
- **IaC**: Terraform (`>= 1.6.0`, single `aws` provider in `us-east-1`; CloudFront & IAM global)
- **AWS Services**: Amazon S3 (4 private buckets), Amazon CloudFront (OAC SigV4), AWS CodePipeline (V2), AWS CodeBuild (`BUILD_GENERAL1_SMALL`), AWS CodeConnections, AWS IAM, Amazon CloudWatch, optional AWS ACM / Route 53 / SNS.

---

## 4. Repository Structure

```text
UC11-Static-Website-CICD/
├── website/                  # 8-section College IT Department static frontend
│   ├── index.html
│   ├── css/styles.css
│   ├── js/{config,data,main}.js
│   └── assets/
├── terraform/                # Modular Terraform (us-east-1)
│   ├── main.tf, variables.tf, outputs.tf
│   ├── storage.tf, cloudfront.tf, certificate-dns.tf
│   ├── iam.tf, pipeline.tf, monitoring.tf
│   ├── backend.tf.example
│   ├── bootstrap/            # Standalone remote state S3 bucket
│   └── environments/         # staging.tfvars & production.tfvars
├── scripts/                  # lint-site.mjs, test-site.mjs, invalidate-cloudfront.sh, verify-deployment.sh
├── docs/                     # Architecture, cost, security, runbook, reliability plan, viva & evidence
├── buildspec.yml             # CodeBuild install, lint, npm audit, vite build, test & dist/ artifact
├── package.json              # dev, build, build:staging, build:production, preview, lint, test
└── vite.config.js            # Vite + HTML/CSS/JS minification
```

---

## 5. Prerequisites & Local Development

- **Required Tools**: Git, Node.js (`v24+`), npm, Terraform (`v1.6+`), AWS CLI v2 (configured via IAM/SSO profile — **never** commit access keys).

```bash
npm install
npm run lint
npm run build
npm test
npm audit --audit-level=high
npm run dev   # http://localhost:5173/ (?env=staging and ?env=production)
```

---

## 6. Terraform Setup, Staging/Production & Cleanup Commands

### Step 1 — Bootstrap Remote State (One-Time)
```bash
cd terraform/bootstrap
terraform init
terraform plan
terraform apply
```

### Step 2 — Provision Infrastructure (`terraform/`)
Copy `terraform/backend.tf.example` to `terraform/backend.tf` (gitignored) with your bootstrapped state bucket, then:
```bash
cd terraform
terraform fmt -recursive
terraform init -migrate-state
terraform validate
terraform plan -out=uc11-main.tfplan
terraform apply uc11-main.tfplan
```
- **Staging vs Production Separation**: Distinct S3 buckets (`...-staging-<account>`, `...-production-<account>`), distinct OACs, distinct CloudFront distributions, and environment-specific `.tfvars` (`environments/staging.tfvars`, `environments/production.tfvars`).
- **Custom Domain & ACM Note**: `enable_custom_domain = false` initially (no custom domain owned); CloudFront default `*.cloudfront.net` HTTPS endpoints are used until a domain is attached in `terraform/certificate-dns.tf`.

### Step 3 — Cleanup After Final Evaluation
```bash
cd terraform
terraform destroy
# Then empty uc11-terraform-state-<account> (including versions) and run:
cd bootstrap
terraform destroy
```

---

## 7. Security, Monitoring, Rollback & Cost

- **Security**: All 4 S3 Block Public Access flags `true`, `AES256` SSE-S3 encryption, `DenyInsecureTransport`, OAC SigV4, least-privilege IAM, strict `npm audit --audit-level=high` gate — see [docs/security.md](docs/security.md).
- **Monitoring**: CloudWatch log groups (14-day retention), `codebuild-failure` & `production-5xx` alarms, and `uc11-static-website-cicd-dashboard`.
- **Rollback & Reliability**: S3 versioning + `BuildArtifact` restore + CloudFront invalidation runbook in [docs/deployment-runbook.md](docs/deployment-runbook.md) and controlled failure plan in [docs/reliability-test-plan.md](docs/reliability-test-plan.md).
- **Cost Estimate**: **\$0.00 – \$0.40/month** in `us-east-1` within/near AWS Free Tier allowances — see [docs/cost-estimate.md](docs/cost-estimate.md).

---

## 8. Verified Test Results & Live vs. Pending AWS Status

### Live in AWS (`us-east-1`, `29/34` Main + `4/4` Bootstrap Resources)
- **Terraform State Bucket (`4/4`)**: `uc11-terraform-state-382767785200` (Block Public Access, `AES256`, versioning, native lockfile).
- **Private S3 & OACs**: `staging`, `production`, `artifacts` buckets (`Block Public Access = true`, `AES256`, versioning) and 2 CloudFront OACs (`E1X4FAA7HE2NYG`, `E9AIJWQIU9XHD`).
- **CI/CD & Monitoring**: `uc11-github-conn` (`AVAILABLE`), `uc11-static-website-cicd-build`, `uc11-static-website-cicd-invalidate`, 7-stage `uc11-static-website-cicd-pipeline` (`V2`), 2 CloudWatch log groups (14d), `codebuild-failure` alarm, and `uc11-static-website-cicd-dashboard`.
- **Staging S3 Deployment**: Succeeded in pipeline executions `f400a223` & `6a764f3b` (`index.html` + `assets/` deployed to private `uc11-static-website-cicd-staging-382767785200`), and `StagingInvalidation` logged `TEMPORARY SKIP` before pausing at `ManualApproval`.

### Pending in AWS (`5/34` CloudFront-Dependent Resources — Not Yet Provisioned)
- **CloudFront Distributions (`2`)**: Staging and Production CloudFront distributions have **not yet been provisioned** due to AWS Support Case `179716521100392` (account CloudFront verification).
- **Dependent Resources (`3`)**: Staging & Production S3 OAC bucket policies and `production_5xx` CloudWatch alarm.
- **Live CloudFront URLs & Real Cache Invalidations**: **Not yet available**; invalidation stages currently log `TEMPORARY SKIP` and do not call CloudFront.

| Check / Execution | Result |
| :--- | :--- |
| `npm run lint`, `npm test`, `npm run build`, `npm audit --audit-level=high` | **Passed** (`0` lint errors, minified `dist/`, `0` vulnerabilities) |
| `terraform fmt -check -recursive terraform/` & `terraform validate` | **Passed** (`29/34` main + `4/4` bootstrap resources live in `us-east-1`) |
| **CodePipeline Staging Runs (`f400a223`, `6a764f3b`)** | **Succeeded** (`Source` → `Build` → `StagingDeploy` → `StagingInvalidation` [`TEMPORARY SKIP`] → paused at `ManualApproval`) |

---

## 9. Exam & Evidence Documentation

- **Evidence Checklist**: [docs/evidence/README.md](docs/evidence/README.md)
- **Viva Q&A (Blueprint Q36–Q54)**: [docs/viva-qa.md](docs/viva-qa.md)
- **50-Question Exam Prep Pack**: [docs/exam-prep-pack.md](docs/exam-prep-pack.md)
- **Viva Master Guide (3/5-min scripts + 30 hard Q&As)**: [docs/viva-master-guide.md](docs/viva-master-guide.md)
