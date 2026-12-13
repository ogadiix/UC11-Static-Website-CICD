# UC11 Evidence Checklist

| ID | Evidence Item | Status | Notes / Location |
| :--- | :--- | :--- | :--- |
| E01 | Architecture diagram & Well-Architected mapping | Ready | `docs/architecture.md` |
| E02 | GitHub repo, `main`/`develop` branches, commit history | Complete | `ogadiix/UC11-Static-Website-CICD` |
| E03 | Terraform files, validation & reviewed plan | In Progress | `terraform/` |
| E04 | Both S3 buckets: Block Public Access, encryption, versioning | Pending Apply | |
| E05 | CloudFront distributions, OAC & restrictive bucket policies | Pending Apply | |
| E06 | ACM certificate & custom domain (or documented limitation) | Documented | Default CloudFront HTTPS initially |
| E07 | CodeBuild build logs & minified `dist/` artifact | Pending Apply | |
| E08 | CodePipeline Source → Build → Staging deploy/invalidation | Pending Apply | |
| E09 | Manual approval waiting state & approval decision | Pending Apply | |
| E10 | Production deployment after approval | Pending Apply | |
| E11 | Staging & Production CloudFront invalidations | Pending Apply | |
| E12 | Direct S3 `403 AccessDenied` & CloudFront `200 OK` | Pending Apply | |
| E13 | CloudWatch dashboard, logs & alarms | Pending Apply | |
| E14 | Failed-build simulation & production unchanged | Pending Apply | |
| E15 | Production rollback/recovery demonstration | Pending Apply | |
| E16 | Cost estimate & resource tags | Ready | `docs/cost-estimate.md` |
| E17 | Final Staging & Production HTTPS URLs | Pending Apply | |
| E18 | Complete README & repository structure | Ready | `README.md` |
| E19 | AWS resource cleanup/deletion evidence | Pending Final Cleanup | |
