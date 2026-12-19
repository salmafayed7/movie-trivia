#!/usr/bin/env bash
# Push frontend changes and clear the CloudFront cache.
# Usage: bash deploy_frontend.sh <bucket-name> <distribution-id> [site-dir]
set -euo pipefail
BUCKET="${1:?usage: deploy_frontend.sh <bucket> <distribution-id> [site-dir]}"
DIST_ID="${2:?usage: deploy_frontend.sh <bucket> <distribution-id> [site-dir]}"
SITE_DIR="${3:-frontend}"
# --delete removes files gone locally; memes/* (seeded + user uploads) is never touched
aws s3 sync "$SITE_DIR" "s3://$BUCKET" --delete --exclude "README.md" --exclude "memes/*"
aws cloudfront create-invalidation --distribution-id "$DIST_ID" --paths "/*" --query Invalidation.Id --output text
echo "Deployed. Cache clears in ~1 minute."
