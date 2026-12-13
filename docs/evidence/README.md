# UC11 Evidence Checklist

All entries below reflect **only** genuinely verified local checks and real AWS resources/executions observed in account `382767785200` (`us-east-1`). No screenshots or unperformed tests are claimed.

| ID | Evidence Item | Status | Observed Evidence / Relative Reference |
| :--- | :--- | :--- | :--- |
| **E01** | Architecture diagram & Well-Architected mapping | **Verified** | [docs/architecture.md](../architecture.md) |
| **E02** | GitHub repo, `main`/`develop` branches, commit history | **Verified** | `ogadiix/UC11-Static-Website-CICD` (`78de976` on `main` & `develop`) |
| **E03** | Terraform files, `fmt`, `validate` & reviewed plans | **Verified** | `terraform fmt -check`, `terraform validate`, `uc11-pipeline.tfplan`, `uc11-invalidate-fix.tfplan` |
| **E04** | S3 buckets: Block Public Access, `AES256`, versioning | **Verified** | `uc11-terraform-state-382767785200` + `staging`, `production`, `artifacts` buckets verified via `aws s3api` |
| **E05** | CloudFront OACs (`sigv4`) & distributions/policies | **Partial** | 2 OACs live (`E1X4FAA7HE2NYG`, `E9AIJWQIU9XHD`); 2 distributions & 2 bucket policies **Pending** (Case `179716521100392`) |
| **E06** | ACM custom-domain certificate (`us-east-1`) | **Pending / Disabled** | `enable_custom_domain = false` (no custom domain available) |
| **E07** | CodeBuild build logs & minified `dist/` artifact | **Verified** | Streams `build/ecdab43f-...` & `build/95a572f3-...` (`Lint passed`, `0 vulnerabilities`, `built in 152ms`, `Tests passed`) |
| **E08** | CodePipeline `Source` → `Build` → `StagingDeploy` → `StagingInvalidation` | **Verified** | Executions `f400a223` & `6a764f3b`; invalidation `TEMPORARY SKIP` logged in `invalidation/ac1603d0-...` |
| **E09** | `ManualApproval` waiting state | **Verified** | `Approve_Production_Release` (`InProgress` on `f400a223`; `6a764f3b` completed Staging) |
| **E10** | Production deployment after approval | **Pending** | Not approved yet; awaiting CloudFront verification + explicit user approval |
| **E11** | Live Staging & Production CloudFront invalidations | **Pending** | Real `create-invalidation` awaits Case `179716521100392` |
| **E12** | Direct S3 `403 AccessDenied` & CloudFront `200 OK` | **Pending** | Awaits CloudFront distributions (Block Public Access already `true`) |
| **E13** | CloudWatch logs, alarms & dashboard | **Partial** | 2 log groups (14d), `codebuild-failure` alarm (`OK`), `uc11-static-website-cicd-dashboard` live; `production_5xx` **Pending** CloudFront |
| **E14** | Controlled build-failure simulation | **Pending (Plan Ready)** | [docs/reliability-test-plan.md](../reliability-test-plan.md) |
| **E15** | Production rollback/recovery procedure | **Pending (Runbook Ready)** | [docs/deployment-runbook.md](../deployment-runbook.md) (`4` S3 object versions verified in Staging) |
| **E16** | Cost estimate & resource tags | **Verified** | [docs/cost-estimate.md](../cost-estimate.md) (`\$0.00–\$0.40/mo`) |
| **E17** | Final Staging & Production HTTPS URLs | **Pending** | Awaits CloudFront Case `179716521100392` |
| **E18** | Complete README, Viva Q&A & Exam Prep Pack | **Verified** | [README.md](../../README.md), [docs/viva-qa.md](../viva-qa.md), [docs/exam-prep-pack.md](../exam-prep-pack.md), [docs/viva-master-guide.md](../viva-master-guide.md) |
| **E19** | AWS resource cleanup/deletion evidence | **Pending Final Cleanup** | To be executed after viva evaluation |
