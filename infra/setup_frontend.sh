#!/usr/bin/env bash
# One-time: create a private S3 bucket + CloudFront distribution (OAC) and upload the site.
# Run in AWS CloudShell (us-east-1).   Usage: bash setup_frontend.sh <bucket-name> [site-dir]
set -euo pipefail
BUCKET="${1:?usage: setup_frontend.sh <globally-unique-bucket-name> [site-dir]}"
SITE_DIR="${2:-frontend}"
REGION=us-east-1
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)

echo "== 1/6 create bucket (private)"
aws s3api create-bucket --bucket "$BUCKET" --region "$REGION"
aws s3api put-public-access-block --bucket "$BUCKET" --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

echo "== 2/6 upload site"
aws s3 sync "$SITE_DIR" "s3://$BUCKET" --exclude "README.md" --exclude "memes/*"

echo "== 3/6 create origin access control"
OAC_ID=$(aws cloudfront create-origin-access-control --origin-access-control-config \
  "Name=${BUCKET}-oac,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3" \
  --query OriginAccessControl.Id --output text)

echo "== 4/6 create distribution"
cat > /tmp/dist.json <<JSON
{
  "CallerReference": "$(date +%s)",
  "Comment": "meme-battle frontend",
  "Enabled": true,
  "DefaultRootObject": "index.html",
  "PriceClass": "PriceClass_100",
  "Origins": { "Quantity": 1, "Items": [ {
    "Id": "s3-site",
    "DomainName": "${BUCKET}.s3.${REGION}.amazonaws.com",
    "S3OriginConfig": { "OriginAccessIdentity": "" },
    "OriginAccessControlId": "${OAC_ID}"
  } ] },
  "DefaultCacheBehavior": {
    "TargetOriginId": "s3-site",
    "ViewerProtocolPolicy": "redirect-to-https",
    "Compress": true,
    "CachePolicyId": "658327ea-f89d-4fab-a63d-7e88639e58f6"
  }
}
JSON
read -r DIST_ID DOMAIN < <(aws cloudfront create-distribution --distribution-config file:///tmp/dist.json \
  --query "Distribution.[Id,DomainName]" --output text)

echo "== 5/6 allow CloudFront to read the bucket"
cat > /tmp/policy.json <<JSON
{ "Version": "2012-10-17", "Statement": [ {
  "Sid": "AllowCloudFrontRead",
  "Effect": "Allow",
  "Principal": { "Service": "cloudfront.amazonaws.com" },
  "Action": "s3:GetObject",
  "Resource": "arn:aws:s3:::${BUCKET}/*",
  "Condition": { "StringEquals": { "AWS:SourceArn": "arn:aws:cloudfront::${ACCOUNT}:distribution/${DIST_ID}" } }
} ] }
JSON
aws s3api put-bucket-policy --bucket "$BUCKET" --policy file:///tmp/policy.json

echo "== 6/6 waiting for CloudFront to deploy (3-8 min)"
aws cloudfront wait distribution-deployed --id "$DIST_ID"

echo
echo "DONE.  Site:  https://${DOMAIN}"
echo "Bucket: $BUCKET    Distribution ID: $DIST_ID"
echo "Update later with:  bash deploy_frontend.sh $BUCKET $DIST_ID"
