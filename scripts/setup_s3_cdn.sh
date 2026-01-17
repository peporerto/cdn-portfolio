#!/bin/bash
# Script to create S3 and OAC with Idempotency
PROJECT_TAG_KEY="Project"
PROJECT_TAG_VALUE="-v2"
REGION="us-east-1"
CONFIG_FILE="config/s3_output.json"

# Ensure config directory exists
mkdir -p config

echo "--- 1. Discovery: Searching for existing bucket by tag ---"
# Searches for a bucket that has the tag Project=CDN-Portfolio
EXISTING_BUCKET_ARN=$(aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=$PROJECT_TAG_KEY,Values=$PROJECT_TAG_VALUE \
    --resource-type-filters s3 \
    --query 'ResourceTagMappingList[0].ResourceARN' \
    --output text)

if [ "$EXISTING_BUCKET_ARN" != "None" ] && [ -n "$EXISTING_BUCKET_ARN" ]; then
    # Extract bucket name from ARN (arn:aws:s3:::bucket-name)
    BUCKET=$(echo $EXISTING_BUCKET_ARN | cut -d':' -f6)
    echo "Resource found: $BUCKET"
else
    echo "Resource not found. Creating new..."
    # Name with timestamp for uniqueness, but we will tag it to find it later
    BUCKET="cdn-portfolio-v2-$(date +%s)"
    
    if aws s3 mb s3://$BUCKET --region $REGION; then
        echo "Bucket created: $BUCKET"
        # IMPORTANT: Tag immediately for future discovery
        aws s3api put-bucket-tagging --bucket $BUCKET --tagging "TagSet=[{Key=$PROJECT_TAG_KEY,Value=$PROJECT_TAG_VALUE}]"
    else
        echo "Error creating bucket"
        exit 1
    fi
fi

echo "--- 2. Validation & Update: Verifying configuration ---"

# Versioning
echo "Verifying Versioning..."
aws s3api put-bucket-versioning --bucket $BUCKET --versioning-configuration Status=Enabled

# Encryption
echo "Verifying Encryption..."
aws s3api put-bucket-encryption --bucket $BUCKET --server-side-encryption-configuration '{"Rules": [{"ApplyServerSideEncryptionByDefault": {"SSEAlgorithm": "AES256"}}]}'

# Public Access Block
echo "Verifying Public Access Block..."
aws s3api put-public-access-block --bucket $BUCKET --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

# Save in config for other scripts
echo "Saving configuration in $CONFIG_FILE..."
echo "{\"BucketName\": \"$BUCKET\"}" > $CONFIG_FILE

echo "--- 3. OAC Idempotency ---"
OAC_NAME="OAC-CDN-Portfolio-v2" # Fixed name for the project to avoid duplicates

EXISTING_OAC_ID=$(aws cloudfront list-origin-access-controls \
    --query "OriginAccessControlList.Items[?Name=='$OAC_NAME'].Id" \
    --output text)

if [ "$EXISTING_OAC_ID" != "None" ] && [ -n "$EXISTING_OAC_ID" ]; then
    OAC_ID=$EXISTING_OAC_ID
    echo "OAC already exists: $OAC_ID"
else
    echo "Creating OAC..."
    OAC_ID=$(aws cloudfront create-origin-access-control \
        --origin-access-control-config "Name=$OAC_NAME,Description=S3Access,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3" \
        --query 'OriginAccessControl.Id' --output text)
    echo "OAC Created: $OAC_ID"
fi

echo "Done! Bucket: $BUCKET"
echo "OAC ID: $OAC_ID"
