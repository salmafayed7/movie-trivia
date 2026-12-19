#!/usr/bin/env bash
# Add the ALB as an origin and route /api/* to it (no caching, Authorization header forwarded).
# Run AFTER the ALB exists.  Usage: bash add_api_origin.sh <distribution-id> <alb-dns-name>
# Needs: aws cli + jq (both present in CloudShell). Safe to re-run.
set -euo pipefail
DIST_ID="${1:?usage: add_api_origin.sh <distribution-id> <alb-dns-name>}"
ALB_DNS="${2:?usage: add_api_origin.sh <distribution-id> <alb-dns-name>}"
CACHING_DISABLED=4135ea2d-6df8-44a3-9df3-4b5a84be39ad          # managed: CachingDisabled
ALL_VIEWER_EXCEPT_HOST=b689b0a8-53d0-40ab-baf2-68738e2966ac    # managed: AllViewerExceptHostHeader

aws cloudfront get-distribution-config --id "$DIST_ID" > /tmp/cfg.json
ETAG=$(jq -r .ETag /tmp/cfg.json)

jq --arg alb "$ALB_DNS" --arg cp "$CACHING_DISABLED" --arg orp "$ALL_VIEWER_EXCEPT_HOST" '
  .DistributionConfig
  | (if any(.Origins.Items[]; .Id == "alb") then . else
       .Origins.Items += [{
         Id: "alb", DomainName: $alb,
         CustomOriginConfig: { HTTPPort: 80, HTTPSPort: 443, OriginProtocolPolicy: "http-only" }
       }] | .Origins.Quantity = (.Origins.Items | length) end)
  | (if any((.CacheBehaviors.Items // [])[]; .PathPattern == "/api/*") then . else
       .CacheBehaviors = { Quantity: 1, Items: ((.CacheBehaviors.Items // []) + [{
         PathPattern: "/api/*", TargetOriginId: "alb",
         ViewerProtocolPolicy: "redirect-to-https", Compress: true,
         AllowedMethods: { Quantity: 7,
           Items: ["GET","HEAD","OPTIONS","PUT","POST","PATCH","DELETE"],
           CachedMethods: { Quantity: 2, Items: ["GET","HEAD"] } },
         CachePolicyId: $cp, OriginRequestPolicyId: $orp
       }]) } end)
' /tmp/cfg.json > /tmp/newcfg.json

aws cloudfront update-distribution --id "$DIST_ID" --if-match "$ETAG" \
  --distribution-config file:///tmp/newcfg.json --query "Distribution.Status" --output text
echo "Updated. Wait ~5 min, then test:  curl https://<cloudfront-domain>/api/health"
