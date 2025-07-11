# SuperNet AWS DevNet Infrastructure
# Deploys 5 t3.medium EC2 instances with EBS storage for SuperNet validators
# Includes load balancer, security groups, and automated deployment

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Variables
variable "environment" {
  description = "Environment name"
  type        = string
  default     = "devnet"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "instance_type" {
  description = "EC2 instance type for validators"
  type        = string
  default     = "t3.medium"
}

variable "validator_count" {
  description = "Number of validator nodes"
  type        = number
  default     = 5
}

variable "key_name" {
  description = "AWS key pair name for SSH access"
  type        = string
  default     = "supernet-devnet"
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access the infrastructure"
  type        = list(string)
  default     = ["0.0.0.0/0"]  # Restrict in production
}

# Data sources
data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# VPC and Networking
resource "aws_vpc" "supernet_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "supernet-${var.environment}-vpc"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

resource "aws_internet_gateway" "supernet_igw" {
  vpc_id = aws_vpc.supernet_vpc.id

  tags = {
    Name        = "supernet-${var.environment}-igw"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

resource "aws_subnet" "supernet_public_subnets" {
  count = min(var.validator_count, length(data.aws_availability_zones.available.names))

  vpc_id                  = aws_vpc.supernet_vpc.id
  cidr_block              = "10.0.${count.index + 1}.0/24"
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name        = "supernet-${var.environment}-public-${count.index + 1}"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

resource "aws_route_table" "supernet_public_rt" {
  vpc_id = aws_vpc.supernet_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.supernet_igw.id
  }

  tags = {
    Name        = "supernet-${var.environment}-public-rt"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

resource "aws_route_table_association" "supernet_public_rta" {
  count = length(aws_subnet.supernet_public_subnets)

  subnet_id      = aws_subnet.supernet_public_subnets[count.index].id
  route_table_id = aws_route_table.supernet_public_rt.id
}

# Security Groups
resource "aws_security_group" "supernet_validator_sg" {
  name_prefix = "supernet-${var.environment}-validator-"
  vpc_id      = aws_vpc.supernet_vpc.id

  # SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  # AvalancheGo HTTP API
  ingress {
    from_port   = 9650
    to_port     = 9650
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  # AvalancheGo Staking
  ingress {
    from_port   = 9651
    to_port     = 9651
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  # Inter-validator communication
  ingress {
    from_port = 9651
    to_port   = 9659
    protocol  = "tcp"
    self      = true
  }

  # Prometheus metrics
  ingress {
    from_port   = 9090
    to_port     = 9090
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  # All outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "supernet-${var.environment}-validator-sg"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

resource "aws_security_group" "supernet_nlb_sg" {
  name_prefix = "supernet-${var.environment}-nlb-"
  vpc_id      = aws_vpc.supernet_vpc.id

  # HTTP API access
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  # RPC access
  ingress {
    from_port   = 9650
    to_port     = 9650
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "supernet-${var.environment}-nlb-sg"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

# IAM Role for EC2 instances
resource "aws_iam_role" "supernet_validator_role" {
  name = "supernet-${var.environment}-validator-role"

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

  tags = {
    Environment = var.environment
    Project     = "SuperNet"
  }
}

resource "aws_iam_role_policy" "supernet_validator_policy" {
  name = "supernet-${var.environment}-validator-policy"
  role = aws_iam_role.supernet_validator_role.id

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
          "arn:aws:s3:::supernet-genesis",
          "arn:aws:s3:::supernet-genesis/*"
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

resource "aws_iam_instance_profile" "supernet_validator_profile" {
  name = "supernet-${var.environment}-validator-profile"
  role = aws_iam_role.supernet_validator_role.name
}

# User Data Script
locals {
  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    environment      = var.environment
    validator_index  = "VALIDATOR_INDEX_PLACEHOLDER"
    genesis_s3_url   = "s3://supernet-genesis/phase1.json"
    docker_image     = "ghcr.io/supernet-org/avalanchego:latest"
    network_id       = "99999"
  }))
}

# EC2 Instances for Validators
resource "aws_instance" "supernet_validators" {
  count = var.validator_count

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name              = var.key_name
  vpc_security_group_ids = [aws_security_group.supernet_validator_sg.id]
  subnet_id             = aws_subnet.supernet_public_subnets[count.index % length(aws_subnet.supernet_public_subnets)].id
  iam_instance_profile  = aws_iam_instance_profile.supernet_validator_profile.name

  user_data = replace(local.user_data, "VALIDATOR_INDEX_PLACEHOLDER", tostring(count.index + 1))

  root_block_device {
    volume_type = "gp3"
    volume_size = 100
    encrypted   = true
    
    tags = {
      Name        = "supernet-${var.environment}-validator-${count.index + 1}-root"
      Environment = var.environment
      Project     = "SuperNet"
    }
  }

  # Additional EBS volume for blockchain data
  ebs_block_device {
    device_name = "/dev/sdf"
    volume_type = "gp3"
    volume_size = 200
    encrypted   = true
    
    tags = {
      Name        = "supernet-${var.environment}-validator-${count.index + 1}-data"
      Environment = var.environment
      Project     = "SuperNet"
    }
  }

  tags = {
    Name        = "supernet-${var.environment}-validator-${count.index + 1}"
    Environment = var.environment
    Project     = "SuperNet"
    Role        = "validator"
    Index       = count.index + 1
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Network Load Balancer
resource "aws_lb" "supernet_nlb" {
  name               = "supernet-${var.environment}-nlb"
  internal           = false
  load_balancer_type = "network"
  subnets            = aws_subnet.supernet_public_subnets[*].id

  enable_deletion_protection = false

  tags = {
    Name        = "supernet-${var.environment}-nlb"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

resource "aws_lb_target_group" "supernet_rpc_tg" {
  name     = "supernet-${var.environment}-rpc-tg"
  port     = 9650
  protocol = "TCP"
  vpc_id   = aws_vpc.supernet_vpc.id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/ext/health"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = {
    Name        = "supernet-${var.environment}-rpc-tg"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

resource "aws_lb_target_group_attachment" "supernet_rpc_tg_attachment" {
  count = var.validator_count

  target_group_arn = aws_lb_target_group.supernet_rpc_tg.arn
  target_id        = aws_instance.supernet_validators[count.index].id
  port             = 9650
}

resource "aws_lb_listener" "supernet_rpc_listener" {
  load_balancer_arn = aws_lb.supernet_nlb.arn
  port              = "9650"
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.supernet_rpc_tg.arn
  }

  tags = {
    Name        = "supernet-${var.environment}-rpc-listener"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

# Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.supernet_vpc.id
}

output "validator_instance_ids" {
  description = "IDs of the validator instances"
  value       = aws_instance.supernet_validators[*].id
}

output "validator_public_ips" {
  description = "Public IP addresses of the validators"
  value       = aws_instance.supernet_validators[*].public_ip
}

output "validator_private_ips" {
  description = "Private IP addresses of the validators"
  value       = aws_instance.supernet_validators[*].private_ip
}

output "load_balancer_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.supernet_nlb.dns_name
}

output "load_balancer_zone_id" {
  description = "Zone ID of the load balancer"
  value       = aws_lb.supernet_nlb.zone_id
}

output "rpc_endpoint" {
  description = "RPC endpoint URL"
  value       = "http://${aws_lb.supernet_nlb.dns_name}:9650/ext/bc/C/rpc"
}
