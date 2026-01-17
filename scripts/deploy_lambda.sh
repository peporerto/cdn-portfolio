#!/bin/bash
# Lambda Deployment Script

FUNCTION_NAME="URLSigner"
ROLE_NAME="LambdaSignerRole"

echo "--- 1. Checking Prerequisites ---"
ROLE_ARN=$(aws iam get-role --role-name $ROLE_NAME --query 'Role.Arn' --output text 2>/dev/null)

if [ -z "$ROLE_ARN" ]; then
    echo "Error: Role '$ROLE_NAME' not found."
    exit 1
fi
echo "Role found: $ROLE_ARN"

echo "--- 2. Preparing Package ---"
# Deep cleanup
rm -rf package
rm -f lambda_package.zip
mkdir package

echo "Installing dependencies (cryptography)..."
pip install --target ./package cryptography > /dev/null

echo "Copying source files and configuration..."
cp src/lambda_signer/lambda_function.py package/

# --- KEY CHANGE HERE ---
# Copying config.json which contains the Base64 key and new IDs
if [ -f "src/lambda_signer/config.json" ]; then
    cp src/lambda_signer/config.json package/
    echo "config.json included in the package."
else
    echo "ERROR: config.json not found. Run ./prepare_lambda.sh first."
    exit 1
fi

echo "Compressing..."
cd package && zip -r -q ../lambda_package.zip . && cd ..

echo "--- 3. Deploying to AWS ---"
FUNCTION_CHECK=$(aws lambda get-function --function-name $FUNCTION_NAME --query 'Configuration.FunctionArn' --output text 2>/dev/null)

if [ -n "$FUNCTION_CHECK" ]; then
    echo "Updating existing function..."
    aws lambda update-function-code --function-name $FUNCTION_NAME --zip-file fileb://lambda_package.zip > /dev/null
else
    echo "Creating new function..."
    aws lambda create-function \
        --function-name $FUNCTION_NAME \
        --runtime python3.9 \
        --role $ROLE_ARN \
        --handler lambda_function.lambda_handler \
        --zip-file fileb://lambda_package.zip \
        --timeout 10 \
        --memory-size 128 > /dev/null
fi

echo "Deployment completed successfully!"