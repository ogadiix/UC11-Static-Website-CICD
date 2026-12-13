# UC11 Cost Estimate (`us-east-1`)

## Assumptions (Academic / Low-Traffic Workload)

- **Region**: `us-east-1` (US East, N. Virginia)
- **Traffic**: ~5 GB/month data transfer, ~100,000 HTTP/HTTPS requests across Staging and Production
- **Storage**: < 100 MB total across Staging S3, Production S3, Artifacts S3, and Terraform State S3
- **CI/CD**: ~15 pipeline executions/month, ~2 minutes per CodeBuild run (`BUILD_GENERAL1_SMALL`), ~6–7 active action minutes per pipeline execution
- **Log Retention**: 14 days in CloudWatch Logs
- **Cleanup**: All AWS resources deleted after final evaluation

## Estimated Monthly Cost Breakdown & Free-Tier Allowances

| AWS Service | Configuration & Pricing Basis | Free-Tier Allowance (if eligible) | Estimated Monthly Cost (USD) |
| :--- | :--- | :--- | :--- |
| **Amazon S3 (Website, Artifacts & TF State)** | 4 buckets (`us-east-1`), < 100 MB total, SSE-S3, versioning + 30d noncurrent lifecycle | 5 GB Standard storage, 20,000 GET, 2,000 PUT (12-mo Free Tier) | ~\$0.01 – \$0.05 (~\$0.023/GB beyond free tier) |
| **Amazon CloudFront** | 2 distributions, `PriceClass_100`, ~5 GB transfer, ~100k requests | 1 TB data transfer out & 10M HTTP/HTTPS requests/month (Always Free) | \$0.00 (within Always Free tier; ~\$0.085/GB beyond) |
| **AWS ACM** | Public TLS certificate (when custom domain is enabled) | Always Free for public certs on CloudFront | \$0.00 |
| **AWS CodePipeline (V2)** | 1 V2 pipeline (`$0.002` per action execution minute after free tier) | 100 action execution minutes/month (Always Free on V2) | \$0.00 – \$0.10 (15 runs × ~7 action min ≈ 105 min) |
| **AWS CodeBuild** | `BUILD_GENERAL1_SMALL` (`$0.005`/build minute beyond free tier) | 100 build minutes/month (Always Free on `BUILD_GENERAL1_SMALL`) | \$0.00 – \$0.15 |
| **Amazon CloudWatch** | 2 log groups (14d retention), 2 metric alarms, 1 dashboard | 5 GB log ingestion/storage, 10 alarm metrics, 3 dashboards (Always Free) | \$0.00 – \$0.10 |
| **Optional SNS Notifications** | `enable_sns_notifications = false` by default | 1,000 email notifications/month (Always Free) | \$0.00 (disabled) |
| **Total Estimated Monthly Cost** | | | **\$0.00 – \$0.40 / month** |

> **Cost Hygiene Notes**:
> - Because `terraform/bootstrap` has `force_destroy = false`, the Terraform state bucket (< 1 MB, typically < \$0.01/month) must be emptied explicitly before final deletion after the viva.
> - Optional SNS email notifications (`enable_sns_notifications = true`) remain free up to 1,000 deliveries/month and \$2.00 per 100,000 thereafter.
