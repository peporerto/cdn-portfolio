#!/bin/bash
BUCKET_NAME=$(jq -r '.BucketName' config/s3_output.json)
DIST_ID=$(jq -r '.Distribution.Id' config/dist-output.json)
LOGS_BUCKET="${BUCKET_NAME}-logs"

echo "1. Creating Logs Bucket..."
aws s3 mb "s3://$LOGS_BUCKET"

echo "2. Configuring permissions for CloudFront to write logs..."
# CloudFront needs ACLs enabled on the logs bucket
aws s3api put-bucket-ownership-controls \
    --bucket "$LOGS_BUCKET" \
    --ownership-controls="Rules=[{ObjectOwnership=BucketOwnerPreferred}]"

echo "3. Enabling Logs on Distribution..."
aws cloudfront get-distribution-config --id $DIST_ID > config/temp_logs.json
ETAG=$(jq -r '.ETag' config/temp_logs.json)

# Modify JSON to add logs bucket
jq ".DistributionConfig | .Logging = {
    \"Enabled\": true,
    \"IncludeCookies\": false,
    \"Bucket\": \"$LOGS_BUCKET.s3.amazonaws.com\",
    \"Prefix\": \"cf-logs/\"
}" config/temp_logs.json > config/final_logs_config.json

aws cloudfront update-distribution \
    --id $DIST_ID \
    --if-match $ETAG \
    --distribution-config file://config/final_logs_config.json > /dev/null

echo "Logs enabled. You will see them at s3://$LOGS_BUCKET/cf-logs/"
