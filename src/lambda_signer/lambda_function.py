import json
import os
from datetime import datetime, timedelta, timezone
from botocore.signers import CloudFrontSigner
from cryptography.hazmat.primitives import serialization, hashes
from cryptography.hazmat.primitives.asymmetric import padding

def rsa_signer(message, private_key):
    return private_key.sign(message, padding.PKCS1v15(), hashes.SHA1())

def lambda_handler(event, context):
    try:
        # 1. Load configuration from config.json
        with open('config.json', 'r') as f:
            config = json.load(f)
        
        # Extract values (using the exact names from the file)
        cdn_domain = config.get('CDN_DOMAIN') or config.get('cloudfront_domain')
        key_id = config.get('KEY_ID') or config.get('key_pair_id')
        
        # 2. Build the dynamic URL
        url = f"https://{cdn_domain}/index.html"
        
        # 3. Load private key (assuming it is in a separate file)
        # If key is INSIDE config.json, use config.get('private_key')
        with open('private_key.pem', 'rb') as key_file:
            private_key = serialization.load_pem_private_key(
                key_file.read(),
                password=None
            )

        # 4. Generate signed URL
        signer = CloudFrontSigner(key_id, lambda msg: rsa_signer(msg, private_key))
        expire_date = datetime.now(timezone.utc) + timedelta(hours=1)
        signed_url = signer.generate_presigned_url(url, date_less_than=expire_date)

        return {
            'statusCode': 200,
            'headers': {
                'Content-Type': 'application/json', 
                'Access-Control-Allow-Origin': '*'
            },
            'body': json.dumps({'signed_url': signed_url})
        }
    except Exception as e:
        return {
            'statusCode': 500,
            'body': json.dumps({'error': str(e), 'msg': 'Check that config.json and private_key.pem exist'})
        }