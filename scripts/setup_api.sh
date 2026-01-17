#!/bin/bash
# 1. Get region and account
AWS_REGION=$(aws configure get region)
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
API_NAME="SignedURLAPI"

echo "Starting API Gateway deployment..."

# 2. Discovery/Create API
echo "Searching for API '$API_NAME'..."
EXISTING_API_ID=$(aws apigateway get-rest-apis --query "items[?name=='$API_NAME'].id" --output text)

if [ "$EXISTING_API_ID" != "None" ] && [ -n "$EXISTING_API_ID" ]; then
    API_ID=$EXISTING_API_ID
    echo "API Found: $API_ID"
else
    echo "Creating API..."
    API_ID=$(aws apigateway create-rest-api \
        --name "$API_NAME" \
        --endpoint-configuration types=REGIONAL \
        --query 'id' --output text)
    echo "API Created: $API_ID"
fi

# 3. Get root resource
ROOT_ID=$(aws apigateway get-resources \
    --rest-api-id ${API_ID} \
    --query 'items[?path==`/`].id' --output text)

# 4. Discovery/Create Resource /generate
RESOURCE_PATH="generate"
echo "Searching for resource '/$RESOURCE_PATH'..."
# get-resources returns a flat list, search by pathPart
RESOURCE_ID=$(aws apigateway get-resources \
    --rest-api-id ${API_ID} \
    --query "items[?pathPart=='$RESOURCE_PATH'].id" \
    --output text)

if [ "$RESOURCE_ID" != "None" ] && [ -n "$RESOURCE_ID" ]; then
    echo "Resource already exists: $RESOURCE_ID"
else
    echo "Creating resource..."
    RESOURCE_ID=$(aws apigateway create-resource \
        --rest-api-id ${API_ID} \
        --parent-id ${ROOT_ID} \
        --path-part "$RESOURCE_PATH" \
        --query 'id' --output text)
    echo "Resource Created: $RESOURCE_ID"
fi

# 5. Create POST Method (Update/Overwrite)
echo "Configuring POST Method..."
aws apigateway put-method \
    --rest-api-id ${API_ID} \
    --resource-id ${RESOURCE_ID} \
    --http-method POST \
    --authorization-type "NONE" \
    > /dev/null

# 6. Integrate with Lambda (Using your function name: URLSigner)
LAMBDA_ARN=$(aws lambda get-function --function-name URLSigner --query 'Configuration.FunctionArn' --output text)

if [ -z "$LAMBDA_ARN" ]; then
    echo "Error: Lambda function 'URLSigner' not found. Make sure to deploy it first."
    # We do not exit with fatal error, maybe we just want to configure the API structure, but we warn.
else
    aws apigateway put-integration \
        --rest-api-id ${API_ID} \
        --resource-id ${RESOURCE_ID} \
        --http-method POST \
        --type AWS_PROXY \
        --integration-http-method POST \
        --uri "arn:aws:apigateway:${AWS_REGION}:lambda:path/2015-03-31/functions/${LAMBDA_ARN}/invocations" \
        > /dev/null
        
    # 7. Grant permissions to API Gateway to invoke the Lambda (Idempotent)
    echo "Configuring Lambda permissions..."
    STATEMENT_ID="apigateway-signedurlapi-prod"
    
    # Check if permission exists by listing policies could be hard, simpler to just try and catch error
    # or check if logic allows.
    # aws lambda get-policy --function-name URLSigner gives a JSON policy.
    
    # We attempt to add permission. If it fails with ResourceConflictException, it means it already exists.
    if aws lambda add-permission \
        --function-name URLSigner \
        --statement-id $STATEMENT_ID \
        --action lambda:InvokeFunction \
        --principal apigateway.amazonaws.com \
        --source-arn "arn:aws:execute-api:${AWS_REGION}:${ACCOUNT_ID}:${API_ID}/*/*" 2>/dev/null; then
        echo "Permission added to Lambda."
    else
        echo "Permission already existed (or another ignorable error occurred)."
    fi
fi

# 8. Deploy API
echo "Deploying API..."
aws apigateway create-deployment \
    --rest-api-id ${API_ID} \
    --stage-name prod \
    > /dev/null

# Save info in config
mkdir -p config
echo "{\"ApiId\": \"$API_ID\", \"ApiUrl\": \"https://${API_ID}.execute-api.${AWS_REGION}.amazonaws.com/prod/generate\"}" > config/api_output.json

echo "------------------------------------------------"
echo "API URL: https://${API_ID}.execute-api.${AWS_REGION}.amazonaws.com/prod/generate"
echo "------------------------------------------------"
