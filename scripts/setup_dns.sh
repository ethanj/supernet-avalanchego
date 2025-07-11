#!/bin/bash

# SuperNet DNS Setup Script
# Configures Route 53 DNS for public RPC endpoints

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TERRAFORM_DIR="$PROJECT_ROOT/infra/aws"

# Default values
DOMAIN_NAME="${DOMAIN_NAME:-supernet.io}"
SUBDOMAIN="${SUBDOMAIN:-rpc-alpha}"
AWS_REGION="${AWS_REGION:-us-west-2}"
AWS_PROFILE="${AWS_PROFILE:-default}"
ENVIRONMENT="${ENVIRONMENT:-devnet}"

# Helper functions
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Print banner
print_banner() {
    echo -e "${PURPLE}"
    cat << 'EOF'
   ____                       _   _      _   
  / ___| _   _ _ __   ___ _ __| \ | | ___| |_ 
  \___ \| | | | '_ \ / _ \ '__|  \| |/ _ \ __|
   ___) | |_| | |_) |  __/ |  | |\  |  __/ |_ 
  |____/ \__,_| .__/ \___|_|  |_| \_|\___|\__|
              |_|                             
  
  🌐 DNS Setup for Public RPC
  📡 Route 53 Configuration
EOF
    echo -e "${NC}"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check required tools
    local required_tools=("aws" "terraform" "dig" "curl")
    for tool in "${required_tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            log_error "$tool is required but not installed"
            exit 1
        fi
    done
    
    # Check AWS CLI configuration
    if ! aws sts get-caller-identity --profile "$AWS_PROFILE" &> /dev/null; then
        log_error "AWS CLI not configured or invalid credentials"
        exit 1
    fi
    
    # Check Terraform directory
    if [ ! -d "$TERRAFORM_DIR" ]; then
        log_error "Terraform directory not found: $TERRAFORM_DIR"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Check if hosted zone exists
check_hosted_zone() {
    log_info "Checking hosted zone for domain: $DOMAIN_NAME"
    
    if aws route53 list-hosted-zones-by-name \
        --dns-name "$DOMAIN_NAME" \
        --profile "$AWS_PROFILE" \
        --query "HostedZones[?Name=='${DOMAIN_NAME}.']" \
        --output text | grep -q "$DOMAIN_NAME"; then
        
        log_success "Hosted zone exists for $DOMAIN_NAME"
        return 0
    else
        log_warning "Hosted zone does not exist for $DOMAIN_NAME"
        return 1
    fi
}

# Create Terraform variables
create_terraform_vars() {
    log_info "Creating Terraform variables..."
    
    cat > "$TERRAFORM_DIR/dns.tfvars" << EOF
# DNS Configuration for SuperNet
domain_name        = "$DOMAIN_NAME"
subdomain          = "$SUBDOMAIN"
create_hosted_zone = $1
environment        = "$ENVIRONMENT"
region             = "$AWS_REGION"
EOF
    
    log_success "Terraform variables created"
}

# Initialize Terraform
init_terraform() {
    log_info "Initializing Terraform..."
    
    cd "$TERRAFORM_DIR"
    terraform init
    
    log_success "Terraform initialized"
}

# Plan Terraform deployment
plan_terraform() {
    log_info "Planning Terraform deployment..."
    
    cd "$TERRAFORM_DIR"
    terraform plan \
        -var-file="dns.tfvars" \
        -out="dns.tfplan"
    
    log_success "Terraform plan created"
}

# Apply Terraform configuration
apply_terraform() {
    log_info "Applying Terraform configuration..."
    
    cd "$TERRAFORM_DIR"
    terraform apply "dns.tfplan"
    
    log_success "Terraform configuration applied"
}

# Get Terraform outputs
get_terraform_outputs() {
    log_info "Getting Terraform outputs..."
    
    cd "$TERRAFORM_DIR"
    
    # Get outputs
    local rpc_fqdn=$(terraform output -raw rpc_endpoint_fqdn 2>/dev/null || echo "")
    local rpc_url=$(terraform output -raw rpc_endpoint_url 2>/dev/null || echo "")
    local health_check_id=$(terraform output -raw health_check_id 2>/dev/null || echo "")
    
    echo "RPC_FQDN=$rpc_fqdn"
    echo "RPC_URL=$rpc_url"
    echo "HEALTH_CHECK_ID=$health_check_id"
}

# Test DNS resolution
test_dns_resolution() {
    local fqdn="$1"
    log_info "Testing DNS resolution for: $fqdn"
    
    # Wait for DNS propagation
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if dig +short "$fqdn" | grep -q .; then
            log_success "DNS resolution successful"
            local resolved_ip=$(dig +short "$fqdn" | head -1)
            log_info "Resolved IP: $resolved_ip"
            return 0
        fi
        
        log_info "Waiting for DNS propagation... ($attempt/$max_attempts)"
        sleep 10
        ((attempt++))
    done
    
    log_error "DNS resolution failed after $max_attempts attempts"
    return 1
}

# Test RPC endpoint
test_rpc_endpoint() {
    local rpc_url="$1"
    log_info "Testing RPC endpoint: $rpc_url"
    
    # Test health endpoint
    if curl -f -s "$rpc_url" >/dev/null; then
        log_success "RPC endpoint is accessible"
        return 0
    else
        log_error "RPC endpoint is not accessible"
        return 1
    fi
}

# Monitor health check
monitor_health_check() {
    local health_check_id="$1"
    log_info "Monitoring health check: $health_check_id"
    
    local max_attempts=10
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        local status=$(aws route53 get-health-check \
            --health-check-id "$health_check_id" \
            --profile "$AWS_PROFILE" \
            --query "HealthCheck.HealthCheckConfig.Type" \
            --output text 2>/dev/null || echo "UNKNOWN")
        
        if [ "$status" != "UNKNOWN" ]; then
            log_success "Health check is configured: $status"
            return 0
        fi
        
        log_info "Waiting for health check... ($attempt/$max_attempts)"
        sleep 5
        ((attempt++))
    done
    
    log_error "Health check monitoring failed"
    return 1
}

# Display summary
display_summary() {
    local rpc_fqdn="$1"
    local rpc_url="$2"
    
    log_info "DNS setup completed successfully!"
    echo ""
    echo "🌐 DNS Configuration:"
    echo "  • Domain: $DOMAIN_NAME"
    echo "  • Subdomain: $SUBDOMAIN"
    echo "  • FQDN: $rpc_fqdn"
    echo "  • Environment: $ENVIRONMENT"
    echo ""
    echo "🔗 Endpoints:"
    echo "  • RPC: $rpc_url"
    echo "  • API: https://api.$DOMAIN_NAME/ext/bc/C/rpc"
    echo "  • WebSocket: wss://ws.$DOMAIN_NAME/ext/bc/C/ws"
    echo ""
    echo "🧪 Testing:"
    echo "  • Health: curl $rpc_url"
    echo "  • DNS: dig $rpc_fqdn"
    echo "  • Chain ID: curl -X POST $rpc_url -H 'Content-Type: application/json' -d '{\"jsonrpc\":\"2.0\",\"method\":\"eth_chainId\",\"params\":[],\"id\":1}'"
    echo ""
    echo "📊 Monitoring:"
    echo "  • CloudWatch alarms configured"
    echo "  • Route 53 health checks active"
    echo "  • SNS notifications enabled"
}

# Cleanup function
cleanup() {
    log_info "Cleaning up temporary files..."
    rm -f "$TERRAFORM_DIR/dns.tfplan"
    rm -f "$TERRAFORM_DIR/dns.tfvars"
}

# Main execution
main() {
    print_banner
    
    case "${1:-}" in
        setup)
            check_prerequisites
            
            # Check if hosted zone exists
            if check_hosted_zone; then
                create_terraform_vars "false"
            else
                log_warning "Hosted zone will be created"
                create_terraform_vars "true"
            fi
            
            init_terraform
            plan_terraform
            
            # Ask for confirmation
            echo ""
            log_warning "Review the Terraform plan above"
            read -p "Do you want to apply these changes? (y/N): " -n 1 -r
            echo
            
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                apply_terraform
                
                # Get outputs and test
                eval $(get_terraform_outputs)
                
                if [ -n "$RPC_FQDN" ]; then
                    test_dns_resolution "$RPC_FQDN"
                    
                    if [ -n "$RPC_URL" ]; then
                        sleep 30  # Wait for load balancer
                        test_rpc_endpoint "$RPC_URL"
                    fi
                    
                    if [ -n "$HEALTH_CHECK_ID" ]; then
                        monitor_health_check "$HEALTH_CHECK_ID"
                    fi
                    
                    display_summary "$RPC_FQDN" "$RPC_URL"
                fi
            else
                log_info "Deployment cancelled"
            fi
            ;;
        test)
            check_prerequisites
            cd "$TERRAFORM_DIR"
            
            eval $(get_terraform_outputs)
            
            if [ -n "$RPC_FQDN" ]; then
                test_dns_resolution "$RPC_FQDN"
            fi
            
            if [ -n "$RPC_URL" ]; then
                test_rpc_endpoint "$RPC_URL"
            fi
            ;;
        destroy)
            check_prerequisites
            
            log_warning "This will destroy all DNS resources"
            read -p "Are you sure? (y/N): " -n 1 -r
            echo
            
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                cd "$TERRAFORM_DIR"
                terraform destroy -auto-approve
                log_success "DNS resources destroyed"
            else
                log_info "Destruction cancelled"
            fi
            ;;
        status)
            check_prerequisites
            cd "$TERRAFORM_DIR"
            
            eval $(get_terraform_outputs)
            
            echo "🌐 DNS Status:"
            echo "  • FQDN: $RPC_FQDN"
            echo "  • RPC URL: $RPC_URL"
            echo "  • Health Check: $HEALTH_CHECK_ID"
            
            if [ -n "$RPC_FQDN" ]; then
                echo ""
                echo "🔍 DNS Resolution:"
                dig +short "$RPC_FQDN" || echo "  No resolution"
                
                echo ""
                echo "🏥 Health Status:"
                if [ -n "$HEALTH_CHECK_ID" ]; then
                    aws route53 get-health-check-status \
                        --health-check-id "$HEALTH_CHECK_ID" \
                        --profile "$AWS_PROFILE" \
                        --query "StatusList[0].Status" \
                        --output text 2>/dev/null || echo "  Unknown"
                fi
            fi
            ;;
        *)
            echo "SuperNet DNS Setup Script"
            echo ""
            echo "Usage: $0 <command>"
            echo ""
            echo "Commands:"
            echo "  setup     Setup DNS configuration with Route 53"
            echo "  test      Test DNS resolution and RPC endpoints"
            echo "  destroy   Destroy DNS resources"
            echo "  status    Show current DNS status"
            echo ""
            echo "Environment Variables:"
            echo "  DOMAIN_NAME   Domain name (default: supernet.io)"
            echo "  SUBDOMAIN     Subdomain (default: rpc-alpha)"
            echo "  AWS_REGION    AWS region (default: us-west-2)"
            echo "  AWS_PROFILE   AWS profile (default: default)"
            echo "  ENVIRONMENT   Environment (default: devnet)"
            echo ""
            echo "Examples:"
            echo "  $0 setup                     # Setup DNS"
            echo "  DOMAIN_NAME=example.com $0 setup  # Custom domain"
            echo "  $0 test                      # Test endpoints"
            echo "  $0 status                    # Check status"
            ;;
    esac
    
    # Cleanup on exit
    trap cleanup EXIT
}

# Run main function
main "$@"
