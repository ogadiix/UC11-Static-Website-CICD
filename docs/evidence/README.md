# UC11 Evidence Checklist

All entries below reflect **only** genuinely verified local checks and real AWS resources/executions observed in account `382767785200` (`us-east-1`). No screenshots or unperformed tests are claimed.

| ID | Evidence Item | Status | Observed Evidence / Command Reference |
| :--- | :--- | :--- | :--- |
| **E01** | Architecture diagram & Well-Architected mapping | **Verified** | [docs/architecture.md](file:///Users/aditya/Desktop/UC11-Static-Website-CICD/docs/architecture.md) |
| **E02** | GitHub repo, `main`/`develop` branches, commit history | **Verified** | `ogadiix/UC11-Static-Website-CICD` (`HEAD` = `da515f5`) |
| **E03** | Terraform files, `fmt`, `validate` & reviewed plans | **Verified** | `terraform fmt -check`, `terraform validate`, `uc11-pipeline.tfplan`, `uc11-invalidate-fix.tfplan` |
| **E04** | S3 buckets: Block Public Access, `AES256`, versioning | **Verified** | `uc11-terraform-state-382767785200` + `staging`, `production`, `artifacts` buckets verified via `aws s3api` |
| **E05** | CloudFront OACs (`sigv4`) & distributions/policies | **Partial** | 2 OACs live (`E1X4FAA7HE2NYG`, `E9AIJWQIU9XHD`); 2 distributions & 2 bucket policies **Pending** (Case `179716521100392`) |
| **E06** | ACM custom-domain certificate (`us-east-1`) | **Documented Limitation** | `enable_custom_domain = false` (no custom domain available) |
| **E07** | CodeBuild build logs & minified `dist/` artifact | **Verified** | Streams `build/ecdab43f-...` & `build/95a572f3-...` (`Lint passed`, `0 vulnerabilities`, `built in 152ms`, `Tests passed`) |
| **E08** | CodePipeline `Source` → `Build` → `StagingDeploy` → `StagingInvalidation` | **Verified** | Executions `f400a223` & `6a764f3b`; invalidation `TEMPORARY SKIP` logged in `invalidation/ac1603d0-...` |
| **E09** | `ManualApproval` waiting state | **Verified** | `Approve_Production_Release` (`InProgress` on `f400a223`; `SUPERSEDED` pipeline `6a764f3b` ready) |
| **E10** | Production deployment after approval | **Pending** | Not approved yet; awaiting CloudFront verification + explicit user approval |
| **E11** | Live Staging & Production CloudFront invalidations | **Pending** | Real `create-invalidation` awaits Case `179716521100392` |
| **E12** | Direct S3 `403 AccessDenied` & CloudFront `200 OK` | **Pending** | Awaits CloudFront distributions (Block Public Access already `true`) |
| **E13** | CloudWatch logs, alarms & dashboard | **Partial** | 2 log groups (14d), `codebuild-failure` alarm (`OK`), `uc11-static-website-cicd-dashboard` live; `production_5xx` pending CloudFront |
| **E14** | Controlled build-failure simulation | **Plan Ready** | [docs/reliability-test-plan.md](file:///Users/aditya/Desktop/UC11-Static-Website-CICD/docs/reliability-test-plan.md) |
| **E15** | Production rollback/recovery procedure | **Runbook Ready** | [docs/deployment-runbook.md](file:///Users/aditya/Desktop/UC11-Static-Website-CICD/docs/deployment-runbook.md) (4 real S3 versions observed in Staging) |
| **E16** | Cost estimate & resource tags | **Verified** | [docs/cost-estimate.md](file:///Users/aditya/Desktop/UC11-Static-Website-CICD/docs/cost-estimate.md) (`\$0.00–\$0.40/mo`) |
| **E17** | Final Staging & Production HTTPS URLs | **Pending** | Awaits CloudFront Case `179716521100392` |
| **E18** | Complete README, Viva Q&A & Exam Prep Pack | **Verified** | [README.md](file:///Users/aditya/Desktop/UC11-Static-Website-CICD/README.md), [docs/viva-qa.md](file:///Users/aditya/Desktop/UC11-Static-Website-CICD/docs/viva-qa.md), [docs/exam-prep-pack.md](file:///Users/aditya/Desktop/UC11-Static-Website-CICD/docs/exam-prep-pack.md) |
| **E19** | AWS resource cleanup/deletion evidence | **Pending Final Cleanup** | To be executed after viva evaluation |
