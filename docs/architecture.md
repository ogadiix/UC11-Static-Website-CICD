# UC11 Architecture & Well-Architected Design

## Designed Target Architecture Diagram

> **Deployment Note**: The diagram below shows the complete **designed target architecture**. Currently, `29/34` main resources (S3 buckets, OACs, IAM, CodeBuild, 7-stage CodePipeline, CloudWatch logs/dashboard/alarm) and `4/4` bootstrap resources are **live**, while the **2 CloudFront distributions** and 3 dependent resources (`enable_cloudfront = true`) are **pending AWS Support Case `179716521100392`**.

```mermaid
flowchart LR
  Dev["Developer<br/>git push (develop)"] --> GH["GitHub Repository<br/>UC11-Static-Website-CICD"]
  GH -->|AWS CodeConnections| CP["AWS CodePipeline (us-east-1)"]

  CP --> S1["1. Source"]
  S1 --> S2["2. Build & Minify<br/>CodeBuild + CloudWatch Logs"]
  S2 --> ART["Versioned BuildArtifact<br/>(S3 Artifact Bucket)"]
  ART --> S3["3. Staging Deploy<br/>Private Staging S3"]
  S3 --> S4["4. Staging Invalidation<br/>CodeBuild"]
  S4 --> S5["5. Manual Approval<br/>Human Inspects Staging"]
  S5 --> S6["6. Production Deploy<br/>Same BuildArtifact -> Prod S3"]
  S6 --> S7["7. Production Invalidation<br/>CodeBuild"]

  S3 -->|OAC SigV4| CFS["Staging CloudFront<br/>HTTPS"]
  S6 -->|OAC SigV4| CFP["Production CloudFront<br/>HTTPS"]
```

## AWS Well-Architected Pillar Mapping

| Pillar | UC11 Implementation |
| :--- | :--- |
| **Operational Excellence** | 7-stage automated CodePipeline, `buildspec.yml`, CloudWatch logs, documented runbooks, and repeatable Terraform IaC. |
| **Security** | Private S3 buckets (Block Public Access + SSE-S3), CloudFront OAC (SigV4), `redirect-to-https`, least-privilege IAM roles, zero keys in Git. |
| **Reliability** | Separate staging and production buckets/distributions, immutable artifact promotion, S3 versioning, CloudWatch alarms, and documented rollback runbook. |
| **Performance Efficiency** | Global CloudFront edge caching, `compress = true`, Vite JS/CSS/HTML minification, and automated cache invalidation. |
| **Cost Optimization** | Serverless static hosting (no EC2/VPC/NAT/DB), `PriceClass_100`, 14-day CloudWatch log retention, S3 noncurrent-version lifecycle expiration. |
| **Sustainability** | Zero always-on compute; resources destroyed cleanly after evaluation. |

## Why a VPC Is Not Required

Amazon S3 and Amazon CloudFront are managed, serverless edge/storage services. Placing static website hosting inside a VPC with subnets, NAT Gateways, and EC2/ALB would add unnecessary cost, operational complexity, and attack surface with zero benefit.

## Custom Domain & ACM Limitation (Initial Phase)

- **Current state**: No custom domain is available, so `enable_custom_domain = false`. Staging and Production use CloudFront's default `https://<id>.cloudfront.net` endpoints.
- **Future activation**: When a domain is available, set `enable_custom_domain = true`, `staging_domain_name`, `production_domain_name`, and `route53_zone_id` (or add CNAME DNS validation records at your DNS provider) and run `terraform apply`. Because the primary region is already `us-east-1`, ACM certificates integrate directly without a secondary provider alias.
