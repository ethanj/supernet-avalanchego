terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# VPC for SuperNet LocalNet
resource "aws_vpc" "supernet_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "supernet-localnet-vpc"
    Environment = "development"
    Project     = "supernet"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "supernet_igw" {
  vpc_id = aws_vpc.supernet_vpc.id

  tags = {
    Name        = "supernet-localnet-igw"
    Environment = "development"
    Project     = "supernet"
  }
}

# Public Subnet
resource "aws_subnet" "supernet_public_subnet" {
  vpc_id                  = aws_vpc.supernet_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name        = "supernet-localnet-public-subnet"
    Environment = "development"
    Project     = "supernet"
  }
}

# Route Table
resource "aws_route_table" "supernet_public_rt" {
  vpc_id = aws_vpc.supernet_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.supernet_igw.id
  }

  tags = {
    Name        = "supernet-localnet-public-rt"
    Environment = "development"
    Project     = "supernet"
  }
}

# Route Table Association
resource "aws_route_table_association" "supernet_public_rta" {
  subnet_id      = aws_subnet.supernet_public_subnet.id
  route_table_id = aws_route_table.supernet_public_rt.id
}

# Security Group
resource "aws_security_group" "supernet_sg" {
  name        = "supernet-localnet-sg"
  description = "Security group for SuperNet LocalNet"
  vpc_id      = aws_vpc.supernet_vpc.id

  # SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # AvalancheGo RPC
  ingress {
    from_port   = 9650
    to_port     = 9650
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # AvalancheGo Staking
  ingress {
    from_port   = 9651
    to_port     = 9651
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Faucet
  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Explorer
  ingress {
    from_port   = 4000
    to_port     = 4000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Grafana
  ingress {
    from_port   = 3001
    to_port     = 3001
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "supernet-localnet-sg"
    Environment = "development"
    Project     = "supernet"
  }
}

# EC2 Instance for LocalNet
resource "aws_instance" "supernet_localnet" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.supernet_public_subnet.id
  vpc_security_group_ids = [aws_security_group.supernet_sg.id]

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    docker_compose_version = "2.24.0"
  }))

  root_block_device {
    volume_type = "gp3"
    volume_size = 100
    encrypted   = true
  }

  tags = {
    Name        = "supernet-localnet"
    Environment = "development"
    Project     = "supernet"
  }
}

# Network Load Balancer
resource "aws_lb" "supernet_nlb" {
  name               = "supernet-localnet-nlb"
  internal           = false
  load_balancer_type = "network"
  subnets            = [aws_subnet.supernet_public_subnet.id]

  enable_deletion_protection = false

  tags = {
    Name        = "supernet-localnet-nlb"
    Environment = "development"
    Project     = "supernet"
  }
}

# Target Group for RPC
resource "aws_lb_target_group" "supernet_rpc_tg" {
  name     = "supernet-rpc-tg"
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
    Name        = "supernet-rpc-tg"
    Environment = "development"
    Project     = "supernet"
  }
}

# Target Group Attachment
resource "aws_lb_target_group_attachment" "supernet_rpc_tga" {
  target_group_arn = aws_lb_target_group.supernet_rpc_tg.arn
  target_id        = aws_instance.supernet_localnet.id
  port             = 9650
}

# Listener for RPC
resource "aws_lb_listener" "supernet_rpc_listener" {
  load_balancer_arn = aws_lb.supernet_nlb.arn
  port              = "9650"
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.supernet_rpc_tg.arn
  }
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
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
