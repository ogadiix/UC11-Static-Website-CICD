# UC11 Security & DevSecOps Controls

1. **Private S3 Origins + Block Public Access**:
   - Staging, Production, and Artifact S3 buckets enforce all four Block Public Access settings (`true`).
   - Bucket policies allow `s3:GetObject` **only** from `cloudfront.amazonaws.com` conditioned on the exact matching `AWS:SourceArn` (Staging distribution → Staging bucket; Production distribution → Production bucket).
   - Non-HTTPS (`aws:SecureTransport = false`) requests to S3 are explicitly denied.
2. **CloudFront Origin Access Control (OAC) & HTTPS**:
   - Uses S3 REST origins (`bucket_regional_domain_name`) with SigV4 OAC — never public S3 website endpoints.
   - `viewer_protocol_policy = "redirect-to-https"` enforces HTTPS for all viewers.
3. **Least-Privilege IAM**:
   - `codepipeline` role is scoped strictly to the CodeConnections ARN, artifact bucket, staging/production buckets, and project CodeBuild projects.
   - `codebuild` role is scoped strictly to the project CloudWatch log groups, artifact bucket, and `cloudfront:CreateInvalidation` / `GetInvalidation` on only the two project CloudFront distribution ARNs.
4. **Credential & Repository Hygiene**:
   - Zero AWS access keys, `.env` files, or `.tfstate` files in Git.
   - `npm audit --audit-level=high` and `npm run lint` run in `buildspec.yml` on every commit.
