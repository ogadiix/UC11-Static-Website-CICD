#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <S3_BUCKET_NAME> <CLOUDFRONT_HTTPS_URL>" >&2
  exit 1
fi

BUCKET_NAME="$1"
CLOUDFRONT_URL="$2"

echo "1. Checking S3 Block Public Access on ${BUCKET_NAME}..."
aws s3api get-public-access-block --bucket "${BUCKET_NAME}"

echo "2. Verifying direct S3 object access returns HTTP 403..."
S3_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "https://${BUCKET_NAME}.s3.us-east-1.amazonaws.com/index.html" || true)
echo "Direct S3 HTTP status: ${S3_STATUS} (expected 403)"

echo "3. Verifying CloudFront HTTPS endpoint returns HTTP 200..."
CF_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "${CLOUDFRONT_URL}")
echo "CloudFront HTTPS status: ${CF_STATUS} (expected 200)"
