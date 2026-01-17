#!/bin/bash
echo "--- LOCKING DOWN: Configuring Trusted Key Groups ---"

# 1. Load IDs
DIST_ID=$(jq -r '.Distribution.Id' config/dist-output.json)
# Here we use the name of the group created at the beginning
KEY_GROUP_NAME="portfolio-key-group"
KEY_GROUP_ID=$(aws cloudfront list-key-groups --query "KeyGroupList.Items[?KeyGroupConfig.Name=='$KEY_GROUP_NAME'].Id" --output text)

if [ -z "$KEY_GROUP_ID" ]; then
    echo "ERROR: Key Group '$KEY_GROUP_NAME' not found. Did you create it?"
    exit 1
fi

# 2. Get current configuration and ETag (needed for update)
aws cloudfront get-distribution-config --id $DIST_ID > dist_config.json
ETAG=$(aws cloudfront get-distribution-config --id $DIST_ID --query 'ETag' --output text)

# 3. Modify JSON to activate the lock
# We use 'jq' to inject the Key Group into DefaultCacheBehavior
jq --arg kgid "$KEY_GROUP_ID" '.DistributionConfig.DefaultCacheBehavior.TrustedKeyGroups = {Enabled: true, Items: [$kgid]}' dist_config.json > updated_config.json

# 4. Upload updated configuration
aws cloudfront update-distribution \
    --id $DIST_ID \
    --if-match $ETAG \
    --distribution-config file://updated_config.json.DistributionConfig > /dev/null

# Cleanup
rm dist_config.json updated_config.json

echo "Lockdown completed: CloudFront now requires signatures from group $KEY_GROUP_NAME."