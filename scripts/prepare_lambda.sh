#!/bin/bash
# Script to prepare Lambda without breaking the private key

# 1. Load IDs from JSON files
K_ID=$(jq -r '.PublicKeyId' config/key_output.json)
CDN_URL=$(jq -r '.Distribution.DomainName' config/dist-output.json)

if [ "$K_ID" == "null" ] || [ "$CDN_URL" == "null" ]; then
    echo "Error: Missing files in config/. Run previous steps."
    exit 1
fi

echo "--- Preparing configuration for Lambda ---"
echo "Key ID: $K_ID"
echo "URL: $CDN_URL"

# 2. Read private key and convert to Base64
# This avoids issues with newlines and forward slashes
PRIV_KEY_B64=$(base64 -w 0 security/keys/private_key.pem)

# 3. Create a config.json file inside the lambda folder
# The Lambda will read this file upon startup
cat > src/lambda_signer/config.json << EOF
{
    "KEY_ID": "$K_ID",
    "CDN_DOMAIN": "$CDN_URL",
    "PRIVATE_KEY_B64": "$PRIV_KEY_B64"
}
EOF

echo "config.json successfully generated in src/lambda_signer/"
echo "The key travels protected in Base64."