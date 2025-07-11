# AWS Setup Guide for SuperNet Sprint 4

## Prerequisites

### 1. AWS Account Creation
1. Go to [aws.amazon.com](https://aws.amazon.com)
2. Click "Create an AWS Account"
3. Follow the sign-up process (requires credit card)
4. **⚠️ IMPORTANT**: Set up billing alerts immediately

### 2. Initial Security Setup
```bash
# Enable MFA on root account
# Create IAM user for daily operations
# Never use root account for regular operations
```

### 3. Install AWS CLI
```bash
# macOS
brew install awscli

# Linux
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configure
aws configure
```

## Cost Management

### Immediate Cost Controls
```bash
# 1. Set up billing alerts
aws budgets create-budget --account-id YOUR_ACCOUNT_ID --budget file://budget.json

# 2. Create cost allocation tags
aws resourcegroupstaggingapi tag-resources \
  --resource-arn-list "arn:aws:ec2:*:*:instance/*" \
  --tags Project=SuperNet,Environment=devnet
```

### Monthly Cost Breakdown
```
💸 5 x t3.medium EC2:     ~$185/month
💿 1.5TB EBS storage:     ~$120/month
⚖️ Network Load Balancer: ~$16/month
🌐 Route 53:              ~$0.50/month
📦 S3 storage:            ~$1/month
📊 CloudWatch:            ~$5/month
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
💰 Total:                ~$327/month
```

## Infrastructure Deployment

### 1. Domain Setup (Required for rpc-alpha.supernet.io)

**Option A: Buy supernet.io domain**
```bash
# Purchase domain through Route 53
aws route53domains register-domain \
  --domain-name supernet.io \
  --duration-in-years 1 \
  --admin-contact file://contact.json \
  --registrant-contact file://contact.json \
  --tech-contact file://contact.json
```

**Option B: Use existing domain**
```bash
# Create hosted zone for subdomain
aws route53 create-hosted-zone \
  --name rpc-alpha.yourdomain.com \
  --caller-reference $(date +%s)
```

### 2. SSH Key Setup
```bash
# Create key pair for EC2 access
aws ec2 create-key-pair \
  --key-name supernet-devnet \
  --query 'KeyMaterial' \
  --output text > ~/.ssh/supernet-devnet.pem

chmod 400 ~/.ssh/supernet-devnet.pem
```

### 3. S3 Genesis Bucket
```bash
# Create S3 bucket for genesis files
aws s3 mb s3://supernet-genesis-$(date +%s)
aws s3 cp genesis/phase1.json s3://supernet-genesis-$(date +%s)/phase1.json
```

### 4. Deploy Infrastructure
```bash
cd infra/aws
terraform init
terraform plan
terraform apply
```

## Testing Setup (Reduced Cost)

### Minimal Configuration
```bash
# Edit infra/aws/localnet.tf
# Change defaults to:
variable "instance_type" {
  default = "t3.small"  # ~$15/month instead of ~$185/month
}

variable "validator_count" {
  default = 1  # Single validator for testing
}
```

### Skip Load Balancer for Testing
```bash
# Comment out NLB resources in localnet.tf
# Use direct EC2 public IP for testing
```

## Monitoring & Alerts

### CloudWatch Setup
```bash
# Create custom dashboard
aws cloudwatch put-dashboard \
  --dashboard-name SuperNet-DevNet \
  --dashboard-body file://dashboard.json

# Set up alarms
aws cloudwatch put-metric-alarm \
  --alarm-name "SuperNet-High-CPU" \
  --alarm-description "Alert when CPU exceeds 80%" \
  --metric-name CPUUtilization \
  --namespace AWS/EC2 \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2
```

### Cost Monitoring
```bash
# Daily cost report
aws ce get-cost-and-usage \
  --time-period Start=2025-01-01,End=2025-01-31 \
  --granularity DAILY \
  --metrics BlendedCost \
  --group-by Type=DIMENSION,Key=SERVICE
```

## Security Best Practices

### 1. IAM Roles and Policies
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ec2:*",
        "s3:*",
        "route53:*",
        "cloudwatch:*"
      ],
      "Resource": "*",
      "Condition": {
        "StringEquals": {
          "aws:RequestedRegion": "us-west-2"
        }
      }
    }
  ]
}
```

### 2. Security Groups
```bash
# Restrict access to specific IPs
# Replace 0.0.0.0/0 with your IP:
YOUR_IP=$(curl -s ifconfig.me)
sed -i "s/0.0.0.0\/0/$YOUR_IP\/32/g" infra/aws/localnet.tf
```

### 3. VPC Security
```bash
# Enable VPC Flow Logs
aws ec2 create-flow-logs \
  --resource-type VPC \
  --resource-ids vpc-12345678 \
  --traffic-type ALL \
  --log-destination-type cloud-watch-logs \
  --log-group-name VPCFlowLogs
```

## Troubleshooting

### Common Issues

1. **Terraform Permission Errors**
```bash
# Check IAM permissions
aws iam get-user
aws iam list-attached-user-policies --user-name YourUsername
```

2. **Instance Launch Failures**
```bash
# Check limits
aws ec2 describe-account-limits --region us-west-2
```

3. **Route 53 DNS Issues**
```bash
# Test DNS resolution
dig rpc-alpha.supernet.io
nslookup rpc-alpha.supernet.io
```

### Debug Commands
```bash
# EC2 instances
aws ec2 describe-instances --region us-west-2

# Load balancer health
aws elbv2 describe-target-health --target-group-arn YOUR_TARGET_GROUP_ARN

# S3 bucket contents
aws s3 ls s3://supernet-genesis --recursive
```

## Cleanup

### Destroy Infrastructure
```bash
cd infra/aws
terraform destroy

# Manual cleanup if needed
aws s3 rm s3://supernet-genesis --recursive
aws s3 rb s3://supernet-genesis
```

### Cancel Unused Services
```bash
# Check for running resources
aws ec2 describe-instances --query 'Reservations[*].Instances[*].{State:State.Name,ID:InstanceId}' --output table
```

## Cost Optimization Tips

1. **Use Spot Instances** for non-critical validators
2. **Schedule start/stop** for development environments
3. **Monitor EBS usage** and resize as needed
4. **Use CloudWatch metrics** to optimize instance sizes
5. **Set up auto-scaling** for production workloads

## Alternative: Local Development

If AWS costs are prohibitive, you can develop locally:

```bash
# Run full stack locally
docker-compose -f compose/localnet.yaml up -d

# Test KV precompile
cd core/subnet-evm/contracts
npm test
```

This won't address the Sprint 4 requirements but allows continued development.
