# UC11 Examination & Viva Preparation Pack

**Project**: UC11 – Static Website CI/CD with S3, CloudFront and Multi-Environment  
**Course**: IT317E DevOps Engineering (B.Tech III Year IT)  
**AWS Account / Region**: `382767785200` / `us-east-1`  
**Repository**: `https://github.com/ogadiix/UC11-Static-Website-CICD` (`develop` & `main` branches)

---

## 1. Two-Minute Project Introduction (Script)

> "Good morning/afternoon. My project is **UC11 – Static Website CI/CD with S3, CloudFront and Multi-Environment**. The goal was to host a responsive College IT Department static website globally over HTTPS without any public S3 buckets or always-on servers, and automate every deployment through a single CI/CD pipeline.
>
> On the frontend, I built an 8-section static College IT Department portal using HTML5, CSS3, modular JavaScript, and Vite, which outputs a minified bundle into `dist/`. It includes an environment indicator (`STAGING` vs `PRODUCTION`) and build metadata (`version`, `commit SHA`, `timestamp`) driven by a single immutable artifact.
>
> On the infrastructure side, I provisioned everything with **Terraform** in `us-east-1` using a bootstrapped, encrypted, versioned S3 remote state bucket with native state locking. Staging and Production have completely separate private S3 buckets (with Block Public Access enabled, SSE-S3 encryption, and versioning), separate Origin Access Controls (OAC with SigV4), and separate CloudFront distributions enforcing HTTPS.
>
> For CI/CD, pushing to the `develop` branch triggers **AWS CodePipeline** via **AWS CodeConnections**. **CodeBuild** runs `npm ci`, linting, `npm audit`, Vite minification, and artifact tests to produce one immutable `BuildArtifact`, deploys it to Staging S3, invalidates Staging CloudFront, pauses at a **Manual Approval** gate for human verification, and then promotes that exact same artifact to Production S3 followed by Production CloudFront invalidation. Monitoring is handled by CloudWatch log groups, alarms, and a dashboard, with least-privilege IAM throughout."

---

## 2. Problem Statement & Objectives

- **Problem Statement**: Traditional static hosting often relies on manual console uploads, publicly exposed S3 buckets, or rebuilding separate artifacts for staging and production, leading to configuration drift, security risks, and stale CDN caches.
- **Objectives**:
  1. Host the static website on private S3 REST origins fronted by CloudFront OAC (SigV4).
  2. Enforce HTTPS end-to-end (with optional `us-east-1` ACM custom-domain support).
  3. Automate `GitHub Commit → Build/Minify/Scan → Staging Deploy → Staging Invalidation → Manual Approval → Production Deploy → Production Invalidation` in one CodePipeline.
  4. Provision and manage all environments reproducibly using Terraform and remote S3 state.
  5. Implement least-privilege IAM, CloudWatch monitoring/alarms, cost hygiene, and a tested rollback runbook.

---

## 3. Architecture, AWS Services & Terraform Explanation

- **S3 (`staging`, `production`, `artifacts`, `tf-state`)**: All 4 buckets in `us-east-1` have Block Public Access (`true` on all 4 flags), `AES256` SSE-S3 encryption, `Enabled` versioning, and 30-day noncurrent-version lifecycle rules.
- **CloudFront + OAC (Global)**: Uses S3 REST origins (`bucket_regional_domain_name`, never S3 website endpoints). Each bucket policy allows `s3:GetObject` only from `cloudfront.amazonaws.com` conditioned on `AWS:SourceArn` of its matching distribution, plus an explicit `Deny` for `aws:SecureTransport = false`.
- **CodeConnections + CodeBuild + CodePipeline V2 (`us-east-1`)**:
  1. `Source`: GitHub `develop` branch via OAuth-based `CodeStarSourceConnection`.
  2. `Build`: `buildspec.yml` runs `npm ci`, `npm run lint`, `npm audit --audit-level=high`, `npm run build`, `npm test` → single `BuildArtifact`.
  3. `StagingDeploy`: Deploys `BuildArtifact` to Staging S3.
  4. `StagingInvalidation`: Runs `aws cloudfront create-invalidation --paths "/*"` on Staging CloudFront.
  5. `ManualApproval`: Pauses pipeline for human verification of Staging.
  6. `ProductionDeploy`: Deploys the **exact same `BuildArtifact`** to Production S3.
  7. `ProductionInvalidation`: Invalidates Production CloudFront.
- **Terraform**: Modular files (`main.tf`, `variables.tf`, `storage.tf`, `cloudfront.tf`, `certificate-dns.tf`, `iam.tf`, `pipeline.tf`, `monitoring.tf`, `outputs.tf`) + standalone `terraform/bootstrap/` state bucket with `use_lockfile = true`.
- **DevSecOps & Monitoring**: Least-privilege IAM roles, zero secrets in Git, `npm audit --audit-level=high` build gate, 14-day CloudWatch log retention, `codebuild-failure` & `production-5xx` alarms, and CloudWatch dashboard.
- **Cost Optimization**: Serverless static hosting (no VPC/NAT/EC2/DB), `PriceClass_100`, lifecycle cleanup, and `terraform destroy` after evaluation (**\$0.00 – \$0.40/month** within/near AWS Free Tier).

---

## 4. Technical Gaps, Limitations & Individual Contribution

- **Custom Domain / ACM Limitation**: No custom domain was available, so `enable_custom_domain = false` uses CloudFront's default `*.cloudfront.net` HTTPS certificates; optional ACM + Route 53 resources are pre-built in `terraform/certificate-dns.tf` for instant activation once a domain is supplied.
- **AWS Support Case `179716521100392`**: Account `382767785200` has **29/34 resources live** in AWS (including the 7-stage CodePipeline, CodeBuild IAM policy, and CloudWatch dashboard); the remaining **5 resources** (2 CloudFront distributions, 2 S3 bucket policies, and `production_5xx` alarm) are blocked by AWS's new-account CloudFront verification (`HTTP 403 AccessDenied`) pending AWS Support Case `179716521100392`.
- **Individual Contribution**: Full design and implementation of the 8-section Vite frontend, lint/test scripts, modular Terraform IaC, remote state bootstrap, least-privilege IAM policies, `buildspec.yml`, rollback/deployment runbooks, and cost/security documentation.

---

## 5. Fifty Likely Viva Questions & Concise Answers

*(Questions 36–54 from Blueprint Section 10 are also documented in [docs/viva-qa.md](file:///Users/aditya/Desktop/UC11-Static-Website-CICD/docs/viva-qa.md).)*

1. **What is UC11?** Static Website CI/CD with private S3, CloudFront OAC, HTTPS, multi-environment (Staging/Production), and Terraform IaC.
2. **Why use a static site instead of EC2/containers?** Static sites require zero servers, have near-zero attack surface, scale globally via CloudFront, and cost pennies/month.
3. **Why Vite?** Fast ES-module bundling, automatic JS/CSS minification (`esbuild`), and clean HTML minification into `dist/`.
4. **How does the site know if it is in STAGING or PRODUCTION?** `website/js/config.js` resolves `?env=` overrides, configured hostnames, or `VITE_APP_ENV`, defaulting safely to `STAGING` while keeping one immutable `BuildArtifact`.
5. **Why is S3 private?** To prevent direct internet access bypassing CloudFront HTTPS, OAC, and caching; direct S3 returns `403 AccessDenied`.
6. **What are the 4 S3 Block Public Access settings?** `block_public_acls`, `block_public_policy`, `ignore_public_acls`, `restrict_public_buckets` — all set to `true`.
7. **What is CloudFront OAC?** Origin Access Control; signs CloudFront-to-S3 requests with SigV4 so only the authorized CloudFront distribution can read S3 objects.
8. **Why OAC instead of OAI?** OAC is AWS's modern replacement for legacy OAI; it supports SigV4, SSE-KMS, and all regions including `us-east-1`.
9. **S3 REST origin vs S3 website endpoint?** REST origin (`bucket_regional_domain_name`) supports private buckets, HTTPS, and OAC; website endpoint requires public buckets, HTTP-only, and cannot use OAC.
10. **How does the S3 bucket policy enforce OAC?** Allows `s3:GetObject` only to `cloudfront.amazonaws.com` when `AWS:SourceArn` matches that distribution's ARN.
11. **How is S3 encryption configured?** Server-side encryption (`SSE-S3` / `AES256`) on all 4 buckets, plus an explicit `Deny` for `aws:SecureTransport = false`.
12. **Why enable S3 versioning?** Preserves prior object versions for recovery/rollback and protects Terraform state against accidental overwrites.
13. **Is S3 versioning alone an automatic rollback?** No. You must explicitly restore the prior object versions/artifact and invalidate CloudFront.
14. **How do you perform a production rollback?** Identify the prior object version or `BuildArtifact`, restore it to Production S3 (`aws s3api copy-object`), and run `aws cloudfront create-invalidation --paths "/*"`.
15. **Why `redirect-to-https` on CloudFront?** Ensures all HTTP requests are automatically upgraded to HTTPS in transit.
16. **Why must ACM certificates for CloudFront be in `us-east-1`?** CloudFront's global edge control plane only reads ACM certificates from `us-east-1`.
17. **Why did you use `us-east-1` for all regional resources?** Co-locating S3, CodeBuild, CodePipeline, and ACM in `us-east-1` eliminates cross-region transfer latency and removes the need for a secondary Terraform provider alias.
18. **How is custom domain support handled without owning a domain?** `enable_custom_domain = false` uses CloudFront's default `*.cloudfront.net` HTTPS URLs; `certificate-dns.tf` activates ACM + Route 53 when `true`.
19. **What is `PriceClass_100`?** Limits CloudFront edge locations to North America & Europe to minimize cost for academic workloads.
20. **Why is a VPC not needed?** S3, CloudFront, CodePipeline, and CodeBuild are managed serverless services; a VPC would add unnecessary NAT/subnet cost and complexity.
21. **What are the 7 CodePipeline stages?** `Source`, `Build`, `StagingDeploy`, `StagingInvalidation`, `ManualApproval`, `ProductionDeploy`, `ProductionInvalidation`.
22. **How does CodePipeline connect to GitHub?** Via AWS CodeConnections (`uc11-github-conn`), using OAuth instead of storing personal access tokens in code.
23. **Which branch triggers the pipeline?** `develop` (configured in `var.github_branch`).
24. **What happens in the `Build` stage?** CodeBuild runs `npm ci`, `npm run lint`, `npm audit --audit-level=high`, `npm run build`, and `npm test`, outputting `dist/` as `BuildArtifact`.
25. **Why promote the same `BuildArtifact` to Production?** Guarantees Production runs the exact tested bytes verified in Staging ("build once, deploy many").
26. **What does the `ManualApproval` stage do?** Pauses the pipeline after Staging deployment/invalidation until a human inspects Staging and approves or rejects.
27. **Why is CloudFront invalidation automated in the pipeline?** So edge caches clear immediately after each S3 deployment (`/*`) without manual console steps.
28. **How are distribution IDs passed to the invalidation CodeBuild project?** Via `EnvironmentVariables` (`DISTRIBUTION_ID`) injected per stage in `pipeline.tf`, never hard-coded in scripts.
29. **What happens if `npm audit --audit-level=high` finds a high vulnerability?** CodeBuild exits non-zero, halting CodePipeline before Staging or Production deployment.
30. **What happens if a build fails?** Deployment stops, Staging/Production stay unchanged, logs go to CloudWatch, and `codebuild-failure` alarm triggers.
31. **How is IAM least privilege enforced?** Separate `codepipeline` and `codebuild` roles scoped to exact bucket ARNs, project ARNs, log group ARNs, and the two CloudFront distribution ARNs.
32. **Are any AWS access keys stored in GitHub?** No. Services use IAM roles, and `scripts/lint-site.mjs` + `.gitignore` prevent key or `.env` commits.
33. **Why did you use Terraform instead of Console clicks?** IaC provides repeatable, version-controlled, peer-reviewable infrastructure and clean `terraform destroy` teardown.
34. **Why is `terraform/bootstrap/` separate from `terraform/`?** The remote state S3 bucket must exist before `terraform/backend.tf` can store `uc11/terraform.tfstate` in it.
35. **How is Terraform state locking handled?** Native S3 lockfile (`use_lockfile = true` in Terraform `>= 1.10` / `1.16.3`), avoiding a separate DynamoDB table.
36. **Why is `terraform/backend.tf` gitignored?** To keep account-specific state bucket config local while tracking `terraform/backend.tf.example` as a template.
37. **Why is `force_destroy = false` on the state bucket but `true` on website buckets?** Protects Terraform state from accidental deletion while allowing easy academic cleanup of website/artifact buckets.
38. **What does `terraform plan -out=uc11-main.tfplan` do?** Saves an exact immutable execution plan so `apply` executes only what was reviewed.
39. **Why must you never reuse a stale `.tfplan` after partial apply?** Because state has changed; you must generate a fresh `terraform plan` against current state.
40. **What CloudWatch resources are configured?** 2 log groups (14-day retention), `codebuild-failure` alarm, `production-5xx` alarm, and `uc11-static-website-cicd-dashboard`.
41. **Why 14-day log retention?** Prevents indefinite CloudWatch Logs storage accumulation and cost.
42. **What is the difference between CodePipeline V1 and V2 pricing?** V1 is \$1/active pipeline/month; V2 charges \$0.002/action execution minute after 100 free minutes/month.
43. **What is the estimated monthly cost of UC11?** \$0.00 – \$0.40/month in `us-east-1` within/near AWS Free Tier allowances.
44. **How do you verify S3 is private after deployment?** `aws s3api get-public-access-block` shows all `true`, direct S3 URL returns `403`, and CloudFront URL returns `200`.
45. **What is `buildspec.yml`?** The YAML specification telling AWS CodeBuild which runtime (`nodejs: 22`), commands, and artifact directory (`dist`) to use.
46. **How do S3 lifecycle rules help cost hygiene?** They abort incomplete multipart uploads after 7 days and expire noncurrent object versions after 30 days.
47. **What tags are applied to resources?** `Project`, `Environment`, and `ManagedBy = "Terraform"` via provider `default_tags`.
48. **What blocked the remaining 8 resources during apply?** AWS account `382767785200` returned HTTP `403 AccessDenied` requiring AWS Support CloudFront account verification (Case `179716521100392`).
49. **How do you clean up all AWS resources after evaluation?** Run `terraform destroy` in `terraform/`, then empty and destroy `terraform/bootstrap/`, and verify zero resources remain.
50. **What are the 4 official UC11 deliverables?** Live Staging URL, Live Production URL, Working 7-stage CI/CD Pipeline, and Complete IaC + README.

---

## 6. Live Demonstration Sequence (and Backup Plan)

### Standard Live Demo (If CloudFront Case `179716521100392` Is Approved Before Exam)
1. Show GitHub repo (`main`/`develop` branches) and `git log --oneline`.
2. Show `terraform state list` (34/34 resources) and `terraform output` (Staging & Production HTTPS URLs).
3. Verify direct S3 URL returns `403 AccessDenied` while Staging CloudFront URL returns `200 OK` over HTTPS with `STAGING` badge.
4. Push a small change to `develop`, watch CodePipeline (`Source` → `Build` → `StagingDeploy` → `StagingInvalidation` → `ManualApproval`), approve in Console, and show Production CloudFront updated.
5. Show CloudWatch dashboard, build logs, and `docs/deployment-runbook.md` rollback steps.

### Backup Demonstration (If CloudFront Remains Blocked by Case `179716521100392`)
1. **Local App Live Demo**: Open `http://localhost:5173/` (`npm run dev`), demonstrate all 8 sections, filters, responsive mobile view, `?env=staging` vs `?env=production` toggle, and run `npm run lint && npm run build && npm test && npm audit --audit-level=high`.
2. **Real Provisioned AWS Resources (29/34 Live)**: Show `terraform state list` and AWS CLI outputs proving all 3 private S3 buckets (Block Public Access, `AES256`, versioning), 2 CloudFront OACs, IAM roles/policies, CodeBuild projects, 7-stage CodePipeline, CodeConnections, and CloudWatch logs/alarm/dashboard are live in `us-east-1`.
3. **Transparent Evidence of External Blocker**: Show the exact AWS 403 `CreateDistributionWithTags` error, Support Case `179716521100392`, and the remaining 5 CloudFront-dependent resources ready to apply (`enable_cloudfront = true`) the moment AWS Support unlocks CloudFront.
