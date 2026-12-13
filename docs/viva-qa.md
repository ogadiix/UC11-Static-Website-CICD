# UC11 Viva Preparation – Questions & Answers

Source: *Section 10 – Viva preparation* of `UC11_Project_Implementation_Execution_Blueprint.docx` (Questions **36–54**).

---

### 36. Why is S3 private instead of publicly accessible?
All three S3 buckets (`staging`, `production`, and `artifacts`) have S3 Block Public Access enabled (`true` on all four settings) so no object can be read or listed directly over the internet. Keeping S3 private prevents bypassing CloudFront HTTPS enforcement, caching, and access controls; direct S3 URLs return `403 AccessDenied`.

### 37. What is CloudFront OAC and how does it authorise access to S3?
Origin Access Control (OAC) is CloudFront's modern mechanism for authenticating requests to private S3 REST origins using AWS Signature Version 4 (SigV4). Each distribution has its own OAC (`signing_behavior = "always"`, `signing_protocol = "sigv4"`), and the matching S3 bucket policy allows `s3:GetObject` **only** from `cloudfront.amazonaws.com` when `AWS:SourceArn` equals that specific CloudFront distribution ARN.

### 38. Why use CloudFront for a static department website?
CloudFront delivers content from global edge locations with low latency, enforces HTTPS (`redirect-to-https`), compresses assets (`compress = true`), caches static files to reduce S3 origin requests, and provides a single secure entry point in front of private S3 origins.

### 39. Why is the ACM certificate in us-east-1 for CloudFront?
Amazon CloudFront is a global service whose edge TLS termination control plane requires ACM certificates for custom domain aliases to be issued or imported in **US East (N. Virginia) (`us-east-1`)**. Because our entire UC11 regional stack also runs in `us-east-1`, Terraform uses a single `us-east-1` provider without needing a secondary ACM provider alias.

### 40. What is the difference between an S3 REST origin and an S3 website endpoint?
An **S3 REST origin** (`bucket_regional_domain_name`, e.g., `<bucket>.s3.us-east-1.amazonaws.com`) supports private buckets, HTTPS to the origin, and CloudFront OAC SigV4 authentication. An **S3 website endpoint** (`s3-website-...`) only supports HTTP, requires public bucket/object access, and **cannot** be used with CloudFront OAC.

### 41. How does CodePipeline detect a GitHub commit?
CodePipeline's `Source` stage uses **AWS CodeConnections** (`CodeStarSourceConnection`, connection `uc11-github-conn`) configured on `ogadiix/UC11-Static-Website-CICD` (`develop` branch). When a commit is pushed to `develop`, GitHub notifies CodeConnections via webhook/OAuth integration, triggering the pipeline and outputting `SourceArtifact`.

### 42. What does CodeBuild do and what is a build artifact?
CodeBuild (`uc11-static-website-cicd-build`, configured by `buildspec.yml`) installs dependencies (`npm ci`), runs `npm run lint` and `npm audit --audit-level=high`, builds and minifies HTML/CSS/JS into `dist/` (`npm run build`), and runs `npm test`. The resulting `dist/` directory is packaged as a single versioned **`BuildArtifact`** stored in the encrypted S3 artifact bucket.

### 43. Why deploy to staging before production?
Deploying to a separate **Staging** S3 bucket and CloudFront distribution lets us verify layout, minified assets, environment indicators, and functionality in a live AWS environment before any end-user-facing Production traffic is affected.

### 44. How does the manual approval stage protect production?
Stage 5 (`ManualApproval` — `Approve_Production_Release`) pauses CodePipeline after `StagingDeploy` and `StagingInvalidation`. Production deployment cannot start until an authorized reviewer inspects the Staging URL and explicitly clicks **Approve** (or **Reject** to abort).

### 45. What is CloudFront invalidation and why is it needed?
CloudFront caches objects at edge locations. After CodePipeline uploads new files to S3, edge nodes would continue serving stale cached objects until their TTL expires. Running `aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION_ID" --paths "/*"` in Stage 4 (Staging) and Stage 7 (Production) clears cached edge copies immediately.

### 46. How does Terraform make infrastructure reproducible?
All S3 buckets, OACs, CloudFront distributions, IAM roles/policies, CodeBuild projects, CodePipeline stages, and CloudWatch monitoring resources are declared in version-controlled `.tf` files (`terraform/`). Running `terraform init`, `terraform plan`, and `terraform apply` recreates the exact environment deterministically and supports clean teardown via `terraform destroy`.

### 47. How are Terraform state and environment separation handled?
- **State**: Remote state is stored in a dedicated, encrypted, versioned S3 bucket (`uc11-terraform-state-382767785200` in `us-east-1`) bootstrapped separately in `terraform/bootstrap/`, using native S3 locking (`use_lockfile = true`). `terraform/backend.tf` is gitignored.
- **Environment separation**: Staging and Production have separate S3 buckets, separate OACs, separate CloudFront distributions, separate bucket policies, and environment-specific `.tfvars` (`staging.tfvars`, `production.tfvars`).

### 48. How does IAM least privilege apply to CodePipeline and CodeBuild?
- `uc11-static-website-cicd-codepipeline-role` is scoped only to `uc11-github-conn`, the `artifacts`/`staging`/`production` S3 buckets, and the two project CodeBuild projects.
- `uc11-static-website-cicd-codebuild-role` is scoped only to the two project CloudWatch log groups, the `artifacts` bucket, and `cloudfront:CreateInvalidation` / `GetInvalidation` on only the Staging and Production CloudFront distribution ARNs.

### 49. How do you prevent AWS credentials from entering GitHub?
We use IAM service roles (never IAM access keys) for CodePipeline and CodeBuild, OAuth-based AWS CodeConnections for GitHub, `.gitignore` rules excluding `.env*`, `*.tfstate*`, `*.tfplan`, and `terraform/backend.tf`, plus secret-pattern checks in `scripts/lint-site.mjs`.

### 50. What happens when a build fails?
If `npm run lint`, `npm audit --audit-level=high`, `npm run build`, or `npm test` exits non-zero in CodeBuild, the `Build` stage fails immediately, CodePipeline halts before `StagingDeploy` and `ProductionDeploy`, Staging and Production remain untouched, logs are written to CloudWatch (`/aws/codebuild/uc11-static-website-cicd-build`), and the `uc11-static-website-cicd-codebuild-failure` CloudWatch alarm triggers.

### 51. How do you restore a previous production website version?
S3 versioning preserves prior object versions, **but S3 versioning alone is not an automatic website rollback**. Per `docs/deployment-runbook.md`, we identify the last known-good version/artifact in S3 (`aws s3api list-object-versions`) or CodePipeline, restore the prior objects to the Production S3 bucket, and run `./scripts/invalidate-cloudfront.sh <PRODUCTION_DISTRIBUTION_ID> "/*"` so CloudFront serves the restored release immediately.

### 52. Which CloudWatch metrics/logs are useful and what alarms are configured?
- **Logs**: `/aws/codebuild/uc11-static-website-cicd-build` and `/aws/codebuild/uc11-static-website-cicd-invalidate` (14-day retention).
- **Metrics & Dashboard**: `AWS/CodeBuild` (`SucceededBuilds`, `FailedBuilds`) and `AWS/CloudFront` (`Requests`, `4xxErrorRate`, `5xxErrorRate`) on `uc11-static-website-cicd-dashboard`.
- **Alarms**: `uc11-static-website-cicd-codebuild-failure` (`FailedBuilds >= 1`) and `uc11-static-website-cicd-production-5xx` (`5xxErrorRate > 1%`).

### 53. Why is a VPC not required for this static S3/CloudFront architecture?
Amazon S3 and Amazon CloudFront are managed, serverless storage and edge delivery services. Adding a VPC with subnets, NAT Gateways, or EC2/ALB instances would add cost, latency, and operational complexity with no benefit for a static frontend.

### 54. What are the main cost drivers and how did you clean up resources?
- **Main cost drivers**: CodePipeline V2 action execution minutes, CodeBuild build minutes, S3 storage/requests, CloudFront data transfer/invalidations, and CloudWatch logs/alarms (estimated **\$0.00 – \$0.40/month** within/near AWS Free Tier allowances).
- **Hygiene & cleanup**: Tagged all resources (`Project`, `Environment`, `ManagedBy`), set 14-day log retention and 30-day S3 noncurrent-version expiration, used `PriceClass_100`, and will destroy all main resources (`terraform destroy`) and empty/destroy the bootstrap state bucket after final evaluation.
