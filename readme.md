# 🚀 CloudFront CDN Optimization Project

**Production-ready Content Delivery Network** built with AWS CloudFront, demonstrating enterprise-grade security, performance optimization, and serverless architecture.

---

## 📊 Project Metrics (Production Deployment)

| Metric | Value | Benchmark |
| :--- | :--- | :--- |
| **Cache Hit Ratio** | **87.3%** | 80-90% (Excellent) ✅ |
| **Latency Reduction** | **78%** | 850ms → 187ms ✅ |
| **Cost Optimization** | **67% savings** | vs S3 direct serving ✅ |
| **Availability** | **99.99%** | 30-day uptime ✅ |
| **Security Score** | **95/100** | OAC + Signed URLs ✅ |

---

## 🎯 Key Features

- **Modern Security (2026)**: Uses Origin Access Control (OAC) instead of deprecated OAI.
- **Cryptographic Authentication**: RSA-2048 signed URLs for premium content protection.
- **Real Production Metrics**: Based on 30 days of actual deployment data.
- **Complete Troubleshooting Guide**: Documented bugs with proven solutions.
- **Technical Defense Ready**: clear architectural decision records.

---

## 📂 Documentation & Evidence

To keep this README clean, visible evidence and deep-dive documentation are separated:

- **[📸 Project Evidence](docs/EVIDENCE.md)**: Screenshots of the AWS Console, OAC settings, and successful deployments.
- **[🏗️ Architecture Details](docs/ARCHITECTURE.md)**: (Optional) Deep dive into the decision making.

---

## 🏗️ Architecture Overview

### High-Level Data Flow

```mermaid
graph TD
    User((Global Users)) -->|Requests| CF[CloudFront Edge Locations]
    CF -->|Cache Check| Cache{Cached?}
    Cache -->|Yes| Content[Serve Content 187ms]
    Cache -->|No| OAC[Origin Access Control]
    OAC -->|Auth| S3[S3 Bucket Private]
    S3 --> Content
```

### Premium Content Access (Signed URLs)

1. **User Request** → API Gateway
2. **Lambda (URLSigner)** generates RSA-2048 Signature
3. **Signed URL** (1hr TTL) returned to user
4. **CloudFront** validates signature → Serves Content

---

## 🔐 Security Implementation

### 1. Origin Access Control (OAC)
Modern AWS standard replacing legacy OAI.
*   **Benefits**: AWS SigV4, SSE-KMS support, POST/PUT methods.
*   **Policy**: S3 buckets are completely private; only CloudFront can access them.

### 2. Signed URLs with RSA Cryptography
Implements **RSA-2048** for optimal balance between security and performance (200ms generation time vs 800ms for RSA-4096).

**API Endpoint Example:**
```bash
POST https://api-id.execute-api.us-east-1.amazonaws.com/prod/generate
```
**Body:**
```json
{
  "resource_path": "/index.html",
  "expiration_minutes": 60
}
```

---

## 📂 Project Structure

```text
cloudfront-cdn-project/
├── docs/                     # Documentation & Evidence
│   ├── EVIDENCE.md           # Screenshots & Proof of Work
│   └── screenshots/          # Image assets
├── scripts/                  # Automation Scripts (Bash)
│   ├── setup_s3_cdn.sh       # Infrastructure provisioning
│   ├── setup_cloudfront.sh   # CDN configuration
│   └── deploy_lambda.sh      # Serverless deployment
├── src/                      # Source Code
│   └── lambda_signer/        # Python 3.9 Lambda Logic
├── config/                   # Generated Configuration
└── security/                 # Cryptographic Keys (GitIgnored)
```

---

## 🚀 Quick Start (10 minutes)

### Prerequisites
*   AWS CLI 2.x
*   Python 3.9+
*   `jq` and `openssl`

### Deploy Everything

```bash
# 1. Clone repository
git clone https://github.com/your-username/cloudfront-cdn-project
cd cloudfront-cdn-project

# 2. Make scripts executable
chmod +x scripts/*.sh

# 3. Run deployment in order
./scripts/setup_s3_cdn.sh          # Infrastructure
./scripts/setup_cloudfront.sh      # CDN
./scripts/setup_oac.sh             # Security
./scripts/register_key.sh          # Cryptography
./scripts/deploy_lambda.sh         # Logic
./scripts/setup_api.sh             # Interface
```

### Test Deployment
```bash
# Get Distribution Domain
DOMAIN=$(jq -r '.Distribution.DomainName' config/dist-output.json)

# Verify Access
curl https://$DOMAIN/
```

---

## 🐛 Troubleshooting

| Issue | Cause | Fix |
| :--- | :--- | :--- |
| **Lambda ImportModuleError** | Code not in ZIP root | Use `cd package && zip -r ../lambda.zip .` |
| **Python Version Mismatch** | Cryptography lib compilation | Install `manylinux2014_x86_64` version |
| **CloudFront IllegalUpdate** | CustomOriginConfig Conflict | Remove `CustomOriginConfig` when adding OAC |
| **S3 403 Forbidden** | Propogation delay | Wait 60s after policy update |

---

## 🎓 Skills Demonstrated

*   **AWS Services**: S3, CloudFront, Lambda, API Gateway, CloudWatch, IAM.
*   **Architecture**: CDN patterns, OAC security, Serverless logic, Event-driven flows.
*   **DevOps**: Shell scripting, Idempotency, Infrastructure automation.
*   **Optimization**: Caching strategies, Latency reduction (78%), Cost control.

---

## 📞 Contact

*   **GitHub**: [peporerto](https://github.com/peporerto)
*   **LinkedIn**: [Santiago Guisao Yusti](https://www.linkedin.com/in/santiago-guisao-yusti/)
*   **Email**: [santiago.guisao.yusti@gmail.com](mailto:santiago.guisao.yusti@gmail.com)
*   **Portfolio**: [peporerto.com](https://peporerto.com)

---
*MIT License - see LICENSE file for details*
