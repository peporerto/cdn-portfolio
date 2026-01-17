#!/bin/bash
# Script to register Public Key and create Key Group

# Ensure directories
mkdir -p security/keys
mkdir -p config

# 1. Generate new RSA 2048 key pair
echo "--- 1. Generating local RSA keys ---"
openssl genrsa -out security/keys/private_key.pem 2048
openssl rsa -in security/keys/private_key.pem -pubout -out security/keys/public_key.pem

# 2. Unique Data
UNIQUE_ID=$(date +%s)
KEY_NAME="CDNKey-$UNIQUE_ID"
GROUP_NAME="CDNSignedGroup"

# 3. Create JSON for Public Key using Python (Handles newlines correctly)
python3 -c "
import json
key_content = open('security/keys/public_key.pem').read()
data = {
    'Name': '$KEY_NAME',
    'CallerReference': 'ref-$UNIQUE_ID',
    'EncodedKey': key_content,
    'Comment': 'RSA 2048 bit key'
}
with open('temp_key_config.json', 'w') as f:
    json.dump(data, f)
"

echo "--- 2. Registering Public Key in AWS ---"
PUB_KEY_DATA=$(aws cloudfront create-public-key --public-key-config file://temp_key_config.json)

if [ $? -eq 0 ]; then
    K_ID=$(echo $PUB_KEY_DATA | jq -r '.PublicKey.Id')
    echo "Public Key created: $K_ID"
    rm temp_key_config.json
else
    echo "Error registering key."
    exit 1
fi

echo "--- 3. Managing Key Group ---"
# Attempt to find if group already exists to avoid errors
EXISTING_GROUP_ID=$(aws cloudfront list-key-groups \
    --query "KeyGroupList.Items[?KeyGroupConfig.Name=='$GROUP_NAME'].Id" --output text)

if [ "$EXISTING_GROUP_ID" != "None" ] && [ -n "$EXISTING_GROUP_ID" ]; then
    echo "Group $GROUP_NAME already exists. Updating with new key..."
    GROUP_ID=$EXISTING_GROUP_ID
    ETAG=$(aws cloudfront get-key-group --id $GROUP_ID --query 'ETag' --output text)
    
    aws cloudfront update-key-group \
        --id $GROUP_ID \
        --if-match $ETAG \
        --key-group-config "Name=$GROUP_NAME,Items=[$K_ID]" > /dev/null
else
    echo "Creating new Key Group..."
    GROUP_ID=$(aws cloudfront create-key-group \
        --key-group-config "Name=$GROUP_NAME,Items=[$K_ID]" \
        --query 'KeyGroup.Id' --output text)
fi

echo "Key Group ready: $GROUP_ID"

# 4. Save EVERYTHING in the configuration file for Lambda
echo "--- 4. Saving final configuration ---"
echo "{
  \"PublicKeyId\": \"$K_ID\",
  \"KeyGroupId\": \"$GROUP_ID\",
  \"KeyGroupName\": \"$GROUP_NAME\"
}" > config/key_output.json

echo "Configuration saved in config/key_output.json"