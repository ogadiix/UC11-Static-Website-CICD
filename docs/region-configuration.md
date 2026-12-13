# AWS Region Configuration (us-east-1)

All regional AWS resources for **UC11 – Static Website CI/CD** are standardized on **US East (N. Virginia) (`us-east-1`)**.

## Service Placement

| Service / Resource | Scope / Region | Notes |
| :--- | :--- | :--- |
| **Amazon S3 (Staging, Production, Artifacts, TF State)** | `us-east-1` | Regional buckets with Block Public Access, SSE-S3 encryption, and versioning |
| **AWS Certificate Manager (ACM)** | `us-east-1` | Required region for CloudFront custom-domain TLS certificates |
| **AWS CodePipeline & AWS CodeBuild** | `us-east-1` | Co-located with S3 artifact and website buckets |
| **AWS CodeConnections** | `us-east-1` | GitHub source integration in the pipeline region |
| **Amazon CloudWatch & SNS** | `us-east-1` | Build logs, pipeline alarms, and notifications |
| **Amazon CloudFront** | Global | Edge CDN fronting the `us-east-1` S3 REST origins via OAC |
| **AWS IAM** | Global | Least-privilege roles and policies for CodePipeline and CodeBuild |

## Provider Simplification

Because the primary region is `us-east-1`, Terraform uses a single `provider "aws"` block (`region = var.aws_region`, defaulting to `us-east-1`). No secondary `alias = "us_east_1"` provider is needed for ACM.
