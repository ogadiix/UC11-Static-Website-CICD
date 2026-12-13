#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <CLOUDFRONT_DISTRIBUTION_ID> [PATHS]" >&2
  exit 1
fi

DISTRIBUTION_ID="$1"
PATHS="${2:-/*}"

echo "Creating CloudFront invalidation for distribution ${DISTRIBUTION_ID} (paths: ${PATHS})..."
INVALIDATION_ID=$(aws cloudfront create-invalidation \
  --distribution-id "${DISTRIBUTION_ID}" \
  --paths "${PATHS}" \
  --query 'Invalidation.Id' \
  --output text)

echo "Invalidation ID: ${INVALIDATION_ID}"
aws cloudfront wait invalidation-completed \
  --distribution-id "${DISTRIBUTION_ID}" \
  --id "${INVALIDATION_ID}"

echo "CloudFront invalidation ${INVALIDATION_ID} completed."
