#!/bin/bash
# Script to create CloudFront Distribution (Idempotent and Validated)

CONFIG_FILE="config/dist-output.json"
TAG_KEY="Project"
TAG_VALUE="CDN-Portfolio-v2"
# Generate a unique reference per second to avoid creation collisions
CALLER_REFERENCE="CDN-Portfolio-v2-$(date +%Y%m%d%H%M%S)"

# Ensure config directory
mkdir -p config

echo "--- 1. Discovery: Searching for existing Distribution ---"

# Look if a distribution with our Tag already exists
EXISTING_DIST_ARN=$(aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=$TAG_KEY,Values=$TAG_VALUE \
    --resource-type-filters cloudfront \
    --query 'ResourceTagMappingList[0].ResourceARN' \
    --output text)

if [ "$EXISTING_DIST_ARN" != "None" ] && [ -n "$EXISTING_DIST_ARN" ]; then
    DIST_ID=$(echo $EXISTING_DIST_ARN | cut -d'/' -f2)
    echo "Distribution found: $DIST_ID"
    DOMAIN_NAME=$(aws cloudfront get-distribution --id $DIST_ID --query 'Distribution.DomainName' --output text)
else
    echo "Distribution not found. Preparing creation..."
    
    # 2. Requirements Validation
    BUCKET_NAME=$(jq -r '.BucketName' config/s3_output.json 2>/dev/null)
    
    if [ -z "$BUCKET_NAME" ] || [ "$BUCKET_NAME" == "null" ]; then
        echo "ERROR: config/s3_output.json not found. Run setup_s3_cdn.sh first."
        exit 1
    fi

    echo "Verifying existence of index.html in s3://$BUCKET_NAME..."
    if ! aws s3 ls "s3://$BUCKET_NAME/index.html" > /dev/null 2>&1; then
        echo "WARNING: index.html not found. CloudFront will show an error until you upload the file."
    else
        echo "index.html detected."
    fi

    ORIGIN_DOMAIN="$BUCKET_NAME.s3.us-east-1.amazonaws.com"
    echo "Creating distribution for: $ORIGIN_DOMAIN"

 # 3. Distribution Creation (Compatible Version)
    DIST_ID=$(aws cloudfront create-distribution \
        --origin-domain-name "$ORIGIN_DOMAIN" \
        --default-root-object index.html \
        --query 'Distribution.Id' \
        --output text)
        
    if [ $? -eq 0 ]; then
        echo "Distribution Created: $DIST_ID"
        
        # Add Tags in a separate step to avoid the previous error
        echo "Tagging distribution..."
        aws cloudfront tag-resource \
            --resource "arn:aws:cloudfront::$(aws sts get-caller-identity --query 'Account' --output text):distribution/$DIST_ID" \
            --tags "Items=[{Key=$TAG_KEY,Value=$TAG_VALUE}]"
            
        sleep 2
        DOMAIN_NAME=$(aws cloudfront get-distribution --id $DIST_ID --query 'Distribution.DomainName' --output text)
    else
        echo "ERROR: Distribution creation failed."
        exit 1
    fi
fi

# 4. Save Output for subsequent scripts (OAC, Lambda, etc)
echo "--- 3. Saving Output ---"
echo "{\"Distribution\": {\"Id\": \"$DIST_ID\", \"DomainName\": \"$DOMAIN_NAME\"}}" > $CONFIG_FILE
echo "Configuration saved in $CONFIG_FILE"
echo "NEXT STEP: Run ./setup_oac.sh to close Bucket access."