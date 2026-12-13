# UC11 – Static Website CI/CD with S3, CloudFront & Multi-Environment

Academic DevOps Engineering project (**IT317E**) implementing a static College IT Department website hosted on private Amazon S3 buckets fronted by Amazon CloudFront with Origin Access Control (OAC), automated via AWS CodePipeline, AWS CodeBuild, and Terraform in **US East (N. Virginia) (`us-east-1`)**.

---

## Architecture Overview

```text
GitHub (develop branch)
  │  (AWS CodeConnections)
  ▼
AWS CodePipeline (us-east-1)
  ├── 1. Source                 (GitHub commit -> SourceArtifact)
  ├── 2. Build                  (CodeBuild: npm ci, lint, audit, vite build -> BuildArtifact)
  ├── 3. StagingDeploy          (Private Staging S3 Bucket)
  ├── 4. StagingInvalidation    (CloudFront Staging Invalidation)
  ├── 5. ManualApproval         (Human inspects Staging URL)
  ├── 6. ProductionDeploy       (Same BuildArtifact -> Private Production S3 Bucket)
  └── 7. ProductionInvalidation (CloudFront Production Invalidation)
```

See [docs/architecture.md](docs/architecture.md) for the full diagram, Well-Architected mapping, and why a VPC is not required.

---

## Technology Stack & AWS Services

- **Frontend**: HTML5, CSS3, ES Modules JavaScript, Vite (`dist/` minified bundle)
- **IaC**: Terraform (`us-east-1` single provider; CloudFront & IAM global)
- **AWS Services**: Amazon S3, Amazon CloudFront (OAC SigV4), AWS CodePipeline (V2), AWS CodeBuild, AWS CodeConnections, AWS IAM, Amazon CloudWatch, optional AWS ACM / Route 53 / SNS.

---

## Repository Structure

```text
UC11-Static-Website-CICD/
├── website/                  # College IT Department static frontend (8 sections)
├── terraform/                # Modular Terraform (storage, cloudfront, iam, pipeline, monitoring)
│   ├── bootstrap/            # Standalone remote state bucket bootstrap
│   └── environments/         # staging.tfvars & production.tfvars
├── scripts/                  # Lint, artifact tests, invalidation & deployment verification
├── docs/                     # Architecture, cost estimate, security, runbook & evidence checklist
├── buildspec.yml             # CodeBuild build, lint, audit, minify & artifact spec
├── package.json              # npm scripts (dev, build, lint, test)
└── vite.config.js            # Vite + HTML/CSS/JS minification config
```

---

## Local Development & Verification

```bash
npm install
npm run lint
npm run build
npm test
npm run dev
```

---

## Terraform & CI/CD Setup

Detailed deployment, CodeConnections OAuth authorization, rollback, and cleanup instructions are in [docs/deployment-runbook.md](docs/deployment-runbook.md).

### Custom Domain & ACM Note

No custom domain is currently attached (`enable_custom_domain = false`). Staging and Production initially use CloudFront's default `https://<id>.cloudfront.net` HTTPS endpoints. Optional ACM + Route 53 resources are pre-built in `terraform/certificate-dns.tf` so a custom domain can be enabled later without redesigning the architecture.

---

## Security, Monitoring & Cost

- **Security Controls**: [docs/security.md](docs/security.md)
- **Cost Estimate (< \$1.00/mo)**: [docs/cost-estimate.md](docs/cost-estimate.md)
- **Evidence Checklist**: [docs/evidence/README.md](docs/evidence/README.md)

---

## Live URLs & Current Deployment Status

- **Staging S3 & Pipeline**: Provisioned & verified in `us-east-1` (`uc11-static-website-cicd-pipeline` executions `f400a223` & `6a764f3b` deployed `dist/` to private `uc11-static-website-cicd-staging-382767785200` and paused at `ManualApproval`).
- **Staging CloudFront HTTPS URL**: *Pending AWS Support Case `179716521100392` (CloudFront account verification)*
- **Production CloudFront HTTPS URL**: *Pending CloudFront verification & `ManualApproval`*
