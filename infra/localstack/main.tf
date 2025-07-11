terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  s3_use_path_style          = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    s3         = "http://localhost:4566"
    ec2        = "http://localhost:4566"
    iam        = "http://localhost:4566"
    cloudwatch = "http://localhost:4566"
    logs       = "http://localhost:4566"
    route53    = "http://localhost:4566"
    elbv2      = "http://localhost:4566"
  }
}

# S3 bucket for genesis files
resource "aws_s3_bucket" "supernet_genesis" {
  bucket = "supernet-genesis-local"
}

resource "aws_s3_bucket_versioning" "supernet_genesis_versioning" {
  bucket = aws_s3_bucket.supernet_genesis.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Upload genesis file (if it exists)
resource "aws_s3_object" "genesis_file" {
  count  = fileexists("../../genesis/genesis.json") ? 1 : 0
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
      },
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData",
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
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

# CloudWatch log group
resource "aws_cloudwatch_log_group" "supernet_logs" {
  name              = "/supernet/localnet"
  retention_in_days = 7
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

output "iam_role_arn" {
  value = aws_iam_role.validator_role.arn
}
