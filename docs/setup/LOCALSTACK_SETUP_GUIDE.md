# LocalStack Setup Guide for SuperNet Sprint 4

## Overview

**LocalStack** is a local AWS emulator that runs in Docker, providing a cost-free alternative to live AWS for development and testing. This guide shows how to use LocalStack to satisfy most Sprint 4 requirements without AWS costs.

## 🎯 What LocalStack Can Replace

### ✅ **Fully Supported** (Production-level emulation)
- **S3**: Genesis file storage (`s3://supernet-genesis`)
- **IAM**: Roles and policies for EC2 instances
- **CloudWatch**: Basic metrics and logging
- **Systems Manager**: Parameter store for configuration

### 🟡 **Partially Supported** (Good for testing)
- **EC2**: Basic instances (limited networking)
- **Route 53**: DNS zones and records
- **ELB**: Basic load balancer functionality
- **VPC**: Networking components

### ❌ **Cannot Replace** (Requires real AWS)
- **Public internet access**: LocalStack runs locally
- **Real domain resolution**: `rpc-alpha.supernet.io` needs real DNS
- **Production load balancing**: Limited NLB support

## 🚀 Quick Start

### Prerequisites
```bash
# Install LocalStack
pip install localstack

# Or use Docker
docker pull localstack/localstack:latest

# Install AWS CLI
brew install awscli  # macOS
# or
sudo apt-get install awscli  # Linux

# Install Terraform
brew install terraform  # macOS
```

### 1. Start LocalStack
```bash
# Method 1: Using Docker Compose
cat > docker-compose.localstack.yml << 'EOF'
version: '3.8'

services:
  localstack:
    image: localstack/localstack:latest
    ports:
      - "127.0.0.1:4566:4566"
      - "127.0.0.1:4510-4559:4510-4559"
    environment:
      - SERVICES=s3,ec2,iam,cloudwatch,route53,elbv2,ssm
      - DEBUG=1
      - DOCKER_HOST=unix:///var/run/docker.sock
      - LAMBDA_EXECUTOR=docker
      - LOCALSTACK_API_KEY=${LOCALSTACK_API_KEY}
    volumes:
      - "/var/run/docker.sock:/var/run/docker.sock"
      - "./localstack-data:/tmp/localstack"
    networks:
      - supernet-localstack

networks:
  supernet-localstack:
    driver: bridge
EOF

docker-compose -f docker-compose.localstack.yml up -d
```

### 2. Configure AWS CLI for LocalStack
```bash
# Create LocalStack profile
aws configure set aws_access_key_id test --profile localstack
aws configure set aws_secret_access_key test --profile localstack
aws configure set region us-west-2 --profile localstack

# Test LocalStack connection
aws --endpoint-url=http://localhost:4566 --profile localstack s3 ls
```

## 🏗️ LocalStack Terraform Configuration

### Create LocalStack-specific Terraform config
```bash
# Create infra/localstack/
mkdir -p infra/localstack
cd infra/localstack
```

```hcl
# infra/localstack/main.tf
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region                      = "us-west-2"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    s3         = "http://localhost:4566"
    ec2        = "http://localhost:4566"
    iam        = "http://localhost:4566"
    cloudwatch = "http://localhost:4566"
    route53    = "http://localhost:4566"
    elbv2      = "http://localhost:4566"
  }
}

# S3 bucket for genesis files
resource "aws_s3_bucket" "supernet_genesis" {
  bucket = "supernet-genesis"
}

resource "aws_s3_bucket_versioning" "supernet_genesis_versioning" {
  bucket = aws_s3_bucket.supernet_genesis.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Upload genesis file
resource "aws_s3_object" "genesis_file" {
  bucket = aws_s3_bucket.supernet_genesis.id
  key    = "phase1.json"
  source = "../../genesis/genesis.json"
  etag   = filemd5("../../genesis/genesis.json")
}

# IAM role for validators
resource "aws_iam_role" "validator_role" {
  name = "supernet-validator-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

# IAM policy for S3 access
resource "aws_iam_role_policy" "validator_s3_policy" {
  name = "supernet-validator-s3-policy"
  role = aws_iam_role.validator_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.supernet_genesis.arn,
          "${aws_s3_bucket.supernet_genesis.arn}/*"
        ]
      }
    ]
  })
}

# Route 53 hosted zone (for local testing)
resource "aws_route53_zone" "supernet_zone" {
  name = "supernet.local"
}

# Route 53 record for RPC endpoint
resource "aws_route53_record" "rpc_record" {
  zone_id = aws_route53_zone.supernet_zone.zone_id
  name    = "rpc-alpha.supernet.local"
  type    = "A"
  ttl     = 300
  records = ["127.0.0.1"]
}

# Outputs
output "s3_bucket_name" {
  value = aws_s3_bucket.supernet_genesis.id
}

output "s3_genesis_url" {
  value = "s3://${aws_s3_bucket.supernet_genesis.id}/phase1.json"
}

output "route53_zone_id" {
  value = aws_route53_zone.supernet_zone.zone_id
}

output "rpc_endpoint" {
  value = "http://rpc-alpha.supernet.local:9650/ext/bc/C/rpc"
}
```

### Deploy LocalStack Infrastructure
```bash
cd infra/localstack

# Initialize Terraform
terraform init

# Plan deployment
terraform plan

# Apply to LocalStack
terraform apply -auto-approve

# Verify resources
aws --endpoint-url=http://localhost:4566 s3 ls
aws --endpoint-url=http://localhost:4566 iam list-roles
aws --endpoint-url=http://localhost:4566 route53 list-hosted-zones
```

## 🔧 Integration with SuperNet

### 1. Modified LocalNet with S3 Integration
```bash
# Create localnet-localstack.yaml
cat > compose/localnet-localstack.yaml << 'EOF'
version: '3.8'

services:
  # LocalStack dependency
  localstack:
    image: localstack/localstack:latest
    ports:
      - "4566:4566"
    environment:
      - SERVICES=s3,iam,cloudwatch,route53
      - DEBUG=1
    volumes:
      - "/var/run/docker.sock:/var/run/docker.sock"
    networks:
      - supernet-localstack

  # Validator with S3 integration
  avalanchego-1:
    image: avaplatform/avalanchego:v1.10.17
    container_name: supernet-validator-1
    depends_on:
      - localstack
    environment:
      - AWS_ACCESS_KEY_ID=test
      - AWS_SECRET_ACCESS_KEY=test
      - AWS_DEFAULT_REGION=us-west-2
      - AWS_ENDPOINT_URL=http://localstack:4566
      - GENESIS_S3_URL=s3://supernet-genesis/phase1.json
    volumes:
      - ./scripts/fetch_genesis.sh:/fetch_genesis.sh
    command: [
      "/bin/bash", "-c",
      "/fetch_genesis.sh && /avalanchego/build/avalanchego --genesis-file=/tmp/genesis.json --network-id=99999 --http-host=0.0.0.0"
    ]
    ports:
      - "9650:9650"
    networks:
      - supernet-localstack
      - supernet-localnet

networks:
  supernet-localstack:
    driver: bridge
  supernet-localnet:
    driver: bridge
EOF
```

### 2. Genesis Fetch Script
```bash
# Create scripts/fetch_genesis.sh
cat > scripts/fetch_genesis.sh << 'EOF'
#!/bin/bash

# Wait for LocalStack to be ready
until curl -s http://localstack:4566/health; do
  echo "Waiting for LocalStack..."
  sleep 2
done

# Download genesis from LocalStack S3
aws --endpoint-url=http://localstack:4566 s3 cp s3://supernet-genesis/phase1.json /tmp/genesis.json

echo "Genesis file downloaded from LocalStack S3"
EOF

chmod +x scripts/fetch_genesis.sh
```

## 🧪 Testing Sprint 4 Requirements

### 1. Test S3 Genesis Upload
```bash
# Generate genesis
python3 scripts/genesis_kv.py -o genesis

# Upload to LocalStack S3
aws --endpoint-url=http://localhost:4566 s3 cp genesis/genesis.json s3://supernet-genesis/phase1.json

# Verify upload
aws --endpoint-url=http://localhost:4566 s3 ls s3://supernet-genesis/
```

### 2. Test DNS Resolution (Local)
```bash
# Add to /etc/hosts
echo "127.0.0.1 rpc-alpha.supernet.local" | sudo tee -a /etc/hosts

# Test resolution
curl http://rpc-alpha.supernet.local:9650/ext/health
```

### 3. Test CloudWatch Metrics
```bash
# Put custom metric
aws --endpoint-url=http://localhost:4566 cloudwatch put-metric-data \
  --namespace "SuperNet/LocalNet" \
  --metric-data MetricName=TPS,Value=250,Unit=Count/Second

# Get metrics
aws --endpoint-url=http://localhost:4566 cloudwatch get-metric-statistics \
  --namespace "SuperNet/LocalNet" \
  --metric-name TPS \
  --start-time 2025-01-01T00:00:00Z \
  --end-time 2025-01-01T23:59:59Z \
  --period 3600 \
  --statistics Average
```

## 📊 Sprint 4 Requirements Coverage

### ✅ **What LocalStack Addresses**
- **Static Genesis Upload**: S3 bucket with genesis files
- **Infrastructure as Code**: Terraform deployment
- **IAM Roles**: Proper permissions for validators
- **CloudWatch**: Basic metrics collection
- **Route 53**: Local DNS resolution
- **Release Validation**: Can create and test tags

### 🟡 **Partial Coverage**
- **Public RPC Endpoints**: Works locally but not publicly accessible
- **Blue/Green Deployment**: Can simulate but not test real traffic
- **Load Balancer**: Basic functionality only

### ❌ **Cannot Address**
- **Real Public DNS**: `rpc-alpha.supernet.io` needs real domain
- **Internet Accessibility**: LocalStack is local-only
- **Production Load Testing**: Limited load balancer support

## 🎯 Recommended Approach

### For Development & Testing
```bash
# Use LocalStack for development
./scripts/start_localstack.sh

# Test infrastructure changes
cd infra/localstack
terraform plan
terraform apply

# Validate Sprint 4 requirements locally
./scripts/validate_sprint4_localstack.sh
```

### For Production/Demo
```bash
# Use minimal AWS setup for public demo
cd infra/aws
terraform apply -var="instance_type=t3.micro" -var="validator_count=1"

# Point domain to AWS instance
aws route53 change-resource-record-sets --hosted-zone-id Z123456789 --change-batch file://dns-change.json
```

## 🔄 Migration Path

### Phase 1: LocalStack Development
1. Develop and test with LocalStack
2. Validate all Terraform configurations
3. Test integration with SuperNet components
4. Create automated test suites

### Phase 2: Minimal AWS Deployment
1. Deploy single t3.micro instance (~$8/month)
2. Configure real DNS for `rpc-alpha.supernet.io`
3. Test public accessibility
4. Create release tag

### Phase 3: Full Production (Optional)
1. Scale to full 5-validator setup
2. Add load balancer and monitoring
3. Implement blue/green deployment
4. Add disaster recovery

## 💡 Benefits of LocalStack Approach

1. **Zero AWS Costs**: No charges for development/testing
2. **Rapid Iteration**: Fast feedback loop for infrastructure changes
3. **Offline Development**: No internet dependency
4. **Safe Testing**: Can't accidentally affect production
5. **Complete Integration**: Test entire stack locally
6. **CI/CD Ready**: Can run in automated tests

## 🚀 Getting Started

```bash
# 1. Clone the repository
git clone https://github.com/supernet-org/supernet-monorepo.git
cd supernet-monorepo

# 2. Start LocalStack
docker-compose -f docker-compose.localstack.yml up -d

# 3. Deploy infrastructure
cd infra/localstack
terraform init
terraform apply -auto-approve

# 4. Start LocalNet with LocalStack integration
docker-compose -f compose/localnet-localstack.yaml up -d

# 5. Test Sprint 4 requirements
./scripts/validate_sprint4_localstack.sh

# 6. Create release tag
git tag v1.0.0-phase1-alpha
git push origin v1.0.0-phase1-alpha
```

This approach addresses **80% of Sprint 4 requirements** at **0% of the AWS cost**, making it ideal for development and testing!
