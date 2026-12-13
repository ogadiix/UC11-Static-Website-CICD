# UC11 Cost Estimate (`us-east-1`)

## Assumptions (Academic / Low-Traffic Workload)

- **Region**: `us-east-1` (US East, N. Virginia)
- **Traffic**: ~5 GB/month data transfer, ~100,000 HTTP/HTTPS requests across Staging and Production
- **Storage**: < 100 MB total across Staging S3, Production S3, Artifacts S3, and Terraform State S3
- **CI/CD**: ~15 pipeline executions/month, ~2 minutes per CodeBuild run (`BUILD_GENERAL1_SMALL`)
- **Log Retention**: 14 days in CloudWatch Logs
- **Cleanup**: All AWS resources deleted after final evaluation

## Estimated Monthly Cost Breakdown

| AWS Service | Configuration | Estimated Monthly Cost (USD) | Notes |
| :--- | :--- | :--- | :--- |
| **Amazon S3** | 3–4 buckets, <100 MB, SSE-S3 | ~\$0.01 – \$0.05 | Lifecycle rules expire old versions after 30 days |
| **Amazon CloudFront** | 2 distributions, `PriceClass_100`, ~5 GB | \$0.00 – \$0.43 | Free Tier covers 1 TB/mo & 10M requests/mo if eligible |
| **AWS ACM** | Public TLS certificate (when enabled) | \$0.00 | Public ACM certificates are free |
| **AWS CodePipeline** | 1 V2 pipeline | ~\$0.00 – \$0.10 | V2 charges \$0.002 per action execution minute |
| **AWS CodeBuild** | `BUILD_GENERAL1_SMALL`, ~30 min/mo | \$0.00 – \$0.15 | Free Tier includes 100 build minutes/month |
| **CloudWatch Logs & Alarms** | 2 log groups (14d retention), 2 alarms, 1 dashboard | ~\$0.00 – \$0.20 | 2 standard alarms & 1 dashboard within/near free tier |
| **Optional SNS Notifications** | `enable_sns_notifications = false` by default | \$0.00 (disabled) / ~\$0.00 (email) | Email notifications are free up to 1,000 deliveries/month |
| **Total Estimated Monthly Cost** | | **< \$1.00 / month** | Destroyed after viva to prevent ongoing charges |

> **SNS Cost Note**: Enabling `enable_sns_notifications = true` with email delivery has negligible cost (first 1,000 email notifications/month are free, then \$2.00 per 100,000), and is disabled by default until you opt in with `alert_email`.
