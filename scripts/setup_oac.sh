#!/bin/bash
# =================================================================
# Master OAC Configuration Script (CloudFront + S3) - FIXED
# =================================================================

# 1. Load variables and validate files
if [[ ! -f config/dist-output.json || ! -f config/s3_output.json ]]; then
    echo "ERROR: Configuration files missing in config/"
    exit 1
fi

DIST_ID=$(jq -r '.Distribution.Id' config/dist-output.json)
BUCKET_NAME=$(jq -r '.BucketName' config/s3_output.json)
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
OAC_NAME="OAC-CDN-Portfolio-v2"

echo "--- STARTING CONFIGURATION FOR: $BUCKET_NAME ---"

# 2. OAC Management (Create or Recover)
OAC_ID=$(aws cloudfront list-origin-access-controls \
    --query "OriginAccessControlList.Items[?Name=='$OAC_NAME'].Id" \
    --output text)

if [ "$OAC_ID" != "None" ] && [ -n "$OAC_ID" ]; then
    echo "OAC found: $OAC_ID"
else
    echo "Creating new OAC..."
    OAC_ID=$(aws cloudfront create-origin-access-control \
        --origin-access-control-config "Name=$OAC_NAME,Description=S3Access,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3" \
        --query 'OriginAccessControl.Id' --output text)
    echo "OAC Created: $OAC_ID"
fi

# 3. CloudFront Synchronization (ILLEGALUPDATE CORRECTION)
echo "--- CONFIGURING CLOUDFRONT ---"
aws cloudfront get-distribution-config --id $DIST_ID > config/temp_dist_config.json
ETAG=$(jq -r '.ETag' config/temp_dist_config.json)

# The key here is 'del(.Origins.Items[0].CustomOriginConfig)' to avoid conflict
jq ".DistributionConfig | 
    del(.Status, .LastModifiedTime, .InProgressInvalidationBatches, .AliasICPRecordId) |
    .Origins.Items[0].S3OriginConfig = {OriginAccessIdentity: \"\"} | 
    .Origins.Items[0].OriginAccessControlId = \"$OAC_ID\" |
    del(.Origins.Items[0].CustomOriginConfig)" \
    config/temp_dist_config.json > config/final_dist_config.json

if aws cloudfront update-distribution \
    --id $DIST_ID \
    --if-match $ETAG \
    --distribution-config file://config/final_dist_config.json > /dev/null; then
    echo "CloudFront linked to OAC successfully."
else
    echo "ERROR: CloudFront update failed. Check generated JSON."
    exit 1
fi

# 4. S3 Policy Application (Handshake)
echo "--- APPLYING SECURITY TO S3 ---"

cat <<EOF > config/s3_oac_policy.json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "AllowCloudFrontServicePrincipal",
            "Effect": "Allow",
            "Principal": {
                "Service": "cloudfront.amazonaws.com"
            },
            "Action": "s3:GetObject",
            "Resource": "arn:aws:s3:::$BUCKET_NAME/*",
            "Condition": {
                "StringEquals": {
                    "AWS:SourceArn": "arn:aws:cloudfront::$ACCOUNT_ID:distribution/$DIST_ID"
                }
            }
        }
    ]
}
EOF

aws s3api put-bucket-policy --bucket $BUCKET_NAME --policy file://config/s3_oac_policy.json
echo "S3 Policy injected successfully."

# 5. Cache Invalidation
echo "--- CLEARING CACHE ---"
aws cloudfront create-invalidation --distribution-id $DIST_ID --paths "/*" > /dev/null
echo "Invalidation sent."

echo "--- PROCESS FINISHED SUCCESSFULLY ---"