# SuperNet Route 53 Configuration
# Creates public DNS records for RPC endpoints

# Variables for DNS configuration
variable "domain_name" {
  description = "Domain name for SuperNet endpoints"
  type        = string
  default     = "supernet.io"
}

variable "subdomain" {
  description = "Subdomain for RPC endpoints"
  type        = string
  default     = "rpc-alpha"
}

variable "create_hosted_zone" {
  description = "Whether to create a new hosted zone"
  type        = bool
  default     = false
}

# Data source for existing hosted zone (if not creating new one)
data "aws_route53_zone" "supernet_zone" {
  count = var.create_hosted_zone ? 0 : 1
  name  = var.domain_name
}

# Create hosted zone if requested
resource "aws_route53_zone" "supernet_zone" {
  count = var.create_hosted_zone ? 1 : 0
  name  = var.domain_name

  tags = {
    Name        = "supernet-${var.environment}-zone"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

# Local values for zone reference
locals {
  zone_id = var.create_hosted_zone ? aws_route53_zone.supernet_zone[0].zone_id : data.aws_route53_zone.supernet_zone[0].zone_id
  fqdn    = "${var.subdomain}.${var.domain_name}"
}

# Health check for the load balancer
resource "aws_route53_health_check" "supernet_rpc_health" {
  fqdn                            = aws_lb.supernet_nlb.dns_name
  port                            = 9650
  type                            = "HTTP"
  resource_path                   = "/ext/health"
  failure_threshold               = 3
  request_interval                = 30
  cloudwatch_logs_region          = var.region
  cloudwatch_alarm_region         = var.region
  insufficient_data_health_status = "Failure"

  tags = {
    Name        = "supernet-${var.environment}-rpc-health"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

# Primary A record pointing to the load balancer
resource "aws_route53_record" "supernet_rpc_primary" {
  zone_id = local.zone_id
  name    = local.fqdn
  type    = "A"

  alias {
    name                   = aws_lb.supernet_nlb.dns_name
    zone_id                = aws_lb.supernet_nlb.zone_id
    evaluate_target_health = true
  }

  set_identifier = "primary"
  
  failover_routing_policy {
    type = "PRIMARY"
  }

  health_check_id = aws_route53_health_check.supernet_rpc_health.id
}

# Backup A record (optional - for disaster recovery)
# This would point to a backup deployment in another region
# resource "aws_route53_record" "supernet_rpc_backup" {
#   zone_id = local.zone_id
#   name    = local.fqdn
#   type    = "A"
#   ttl     = 300
#   records = ["1.2.3.4"]  # Backup IP address
#   
#   set_identifier = "backup"
#   
#   failover_routing_policy {
#     type = "SECONDARY"
#   }
# }

# CNAME records for different services
resource "aws_route53_record" "supernet_api_cname" {
  zone_id = local.zone_id
  name    = "api.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = [local.fqdn]
}

resource "aws_route53_record" "supernet_ws_cname" {
  zone_id = local.zone_id
  name    = "ws.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = [local.fqdn]
}

# TXT record for verification and metadata
resource "aws_route53_record" "supernet_txt" {
  zone_id = local.zone_id
  name    = "_supernet.${var.domain_name}"
  type    = "TXT"
  ttl     = 300
  records = [
    "v=supernet1; network=localnet; chain_id=99999; validators=5",
    "genesis=https://supernet-genesis.s3.amazonaws.com/phase1.json"
  ]
}

# SRV record for service discovery
resource "aws_route53_record" "supernet_srv" {
  zone_id = local.zone_id
  name    = "_avalanche._tcp.${var.domain_name}"
  type    = "SRV"
  ttl     = 300
  records = [
    "10 5 9650 ${local.fqdn}",
    "10 5 9651 ${local.fqdn}"
  ]
}

# CloudWatch alarms for DNS health
resource "aws_cloudwatch_metric_alarm" "dns_health_alarm" {
  alarm_name          = "supernet-${var.environment}-dns-health"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "HealthCheckStatus"
  namespace           = "AWS/Route53"
  period              = "60"
  statistic           = "Minimum"
  threshold           = "1"
  alarm_description   = "This metric monitors SuperNet RPC endpoint health"
  alarm_actions       = [aws_sns_topic.supernet_alerts.arn]

  dimensions = {
    HealthCheckId = aws_route53_health_check.supernet_rpc_health.id
  }

  tags = {
    Name        = "supernet-${var.environment}-dns-health-alarm"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

# SNS topic for alerts
resource "aws_sns_topic" "supernet_alerts" {
  name = "supernet-${var.environment}-alerts"

  tags = {
    Name        = "supernet-${var.environment}-alerts"
    Environment = var.environment
    Project     = "SuperNet"
  }
}

# SNS topic policy
resource "aws_sns_topic_policy" "supernet_alerts_policy" {
  arn = aws_sns_topic.supernet_alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudwatch.amazonaws.com"
        }
        Action   = "SNS:Publish"
        Resource = aws_sns_topic.supernet_alerts.arn
      }
    ]
  })
}

# Output values
output "dns_zone_id" {
  description = "Route 53 hosted zone ID"
  value       = local.zone_id
}

output "rpc_endpoint_fqdn" {
  description = "Fully qualified domain name for RPC endpoint"
  value       = local.fqdn
}

output "rpc_endpoint_url" {
  description = "Complete RPC endpoint URL"
  value       = "https://${local.fqdn}/ext/bc/C/rpc"
}

output "api_endpoint_url" {
  description = "API endpoint URL"
  value       = "https://api.${var.domain_name}/ext/bc/C/rpc"
}

output "websocket_endpoint_url" {
  description = "WebSocket endpoint URL"
  value       = "wss://ws.${var.domain_name}/ext/bc/C/ws"
}

output "health_check_id" {
  description = "Route 53 health check ID"
  value       = aws_route53_health_check.supernet_rpc_health.id
}

output "sns_topic_arn" {
  description = "SNS topic ARN for alerts"
  value       = aws_sns_topic.supernet_alerts.arn
}

# Name servers output (if creating hosted zone)
output "name_servers" {
  description = "Name servers for the hosted zone"
  value       = var.create_hosted_zone ? aws_route53_zone.supernet_zone[0].name_servers : null
}
