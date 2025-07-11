#!/bin/bash

# SuperNet Blue/Green Deployment Script for Fuji Testnet
# Implements zero-downtime deployment strategy with automated rollback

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

# Deployment configuration
ENVIRONMENT="${ENVIRONMENT:-fuji}"
AWS_REGION="${AWS_REGION:-us-west-2}"
AWS_PROFILE="${AWS_PROFILE:-default}"
DEPLOYMENT_TIMEOUT="${DEPLOYMENT_TIMEOUT:-1800}"  # 30 minutes
HEALTH_CHECK_TIMEOUT="${HEALTH_CHECK_TIMEOUT:-300}"  # 5 minutes
ROLLBACK_ENABLED="${ROLLBACK_ENABLED:-true}"

# Blue/Green configuration
BLUE_SUFFIX="blue"
GREEN_SUFFIX="green"
CURRENT_COLOR=""
NEW_COLOR=""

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

log_step() {
    echo -e "${PURPLE}🔄 $1${NC}"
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

  🚀 Blue/Green Deployment
  🌊 Zero-Downtime Strategy
EOF
    echo -e "${NC}"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    # Check required tools
    local required_tools=("aws" "terraform" "docker" "curl" "jq")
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

    # Check Docker daemon
    if ! docker info &> /dev/null; then
        log_error "Docker daemon is not running"
        exit 1
    fi

    log_success "Prerequisites check passed"
}

# Determine current deployment color
get_current_color() {
    log_info "Determining current deployment color..."

    # Check which color is currently active by querying load balancer targets
    local blue_targets=$(aws elbv2 describe-target-health \
        --target-group-arn "$(get_target_group_arn $BLUE_SUFFIX)" \
        --profile "$AWS_PROFILE" \
        --query "TargetHealthDescriptions[?TargetHealth.State=='healthy']" \
        --output text 2>/dev/null | wc -l || echo "0")

    local green_targets=$(aws elbv2 describe-target-health \
        --target-group-arn "$(get_target_group_arn $GREEN_SUFFIX)" \
        --profile "$AWS_PROFILE" \
        --query "TargetHealthDescriptions[?TargetHealth.State=='healthy']" \
        --output text 2>/dev/null | wc -l || echo "0")

    if [ "$blue_targets" -gt 0 ] && [ "$green_targets" -eq 0 ]; then
        CURRENT_COLOR="$BLUE_SUFFIX"
        NEW_COLOR="$GREEN_SUFFIX"
    elif [ "$green_targets" -gt 0 ] && [ "$blue_targets" -eq 0 ]; then
        CURRENT_COLOR="$GREEN_SUFFIX"
        NEW_COLOR="$BLUE_SUFFIX"
    elif [ "$blue_targets" -eq 0 ] && [ "$green_targets" -eq 0 ]; then
        # First deployment
        CURRENT_COLOR=""
        NEW_COLOR="$BLUE_SUFFIX"
    else
        log_error "Both blue and green environments are active - manual intervention required"
        exit 1
    fi

    log_info "Current color: ${CURRENT_COLOR:-none}"
    log_info "New color: $NEW_COLOR"
}

# Get target group ARN
get_target_group_arn() {
    local color="$1"
    aws elbv2 describe-target-groups \
        --names "supernet-$ENVIRONMENT-$color-tg" \
        --profile "$AWS_PROFILE" \
        --query "TargetGroups[0].TargetGroupArn" \
        --output text 2>/dev/null || echo ""
}

# Build and push Docker images
build_and_push_images() {
    log_step "Building and pushing Docker images..."

    # Get ECR repository URI
    local ecr_repo=$(aws ecr describe-repositories \
        --repository-names "supernet/avalanchego" \
        --profile "$AWS_PROFILE" \
        --query "repositories[0].repositoryUri" \
        --output text 2>/dev/null || echo "")

    if [ -z "$ecr_repo" ]; then
        log_error "ECR repository not found"
        exit 1
    fi

    # Login to ECR
    aws ecr get-login-password --region "$AWS_REGION" --profile "$AWS_PROFILE" | \
        docker login --username AWS --password-stdin "$ecr_repo"

    # Build image with deployment tag
    local deployment_tag="$ENVIRONMENT-$(date +%Y%m%d-%H%M%S)-$(git rev-parse --short HEAD)"
    local image_uri="$ecr_repo:$deployment_tag"

    log_info "Building image: $image_uri"
    docker build -t "$image_uri" "$PROJECT_ROOT"

    # Push image
    log_info "Pushing image to ECR..."
    docker push "$image_uri"

    # Tag as latest for the new color
    local color_tag="$ecr_repo:$NEW_COLOR-latest"
    docker tag "$image_uri" "$color_tag"
    docker push "$color_tag"

    log_success "Images built and pushed successfully"
    echo "DEPLOYMENT_IMAGE=$image_uri"
}

# Deploy new environment
deploy_new_environment() {
    local image_uri="$1"
    log_step "Deploying new environment ($NEW_COLOR)..."

    # Create Terraform variables for new deployment
    cat > "$TERRAFORM_DIR/deploy-$NEW_COLOR.tfvars" << EOF
environment = "$ENVIRONMENT"
deployment_color = "$NEW_COLOR"
docker_image = "$image_uri"
region = "$AWS_REGION"
validator_count = 5
instance_type = "t3.medium"
EOF

    # Initialize and plan Terraform
    cd "$TERRAFORM_DIR"
    terraform init
    terraform plan \
        -var-file="deploy-$NEW_COLOR.tfvars" \
        -out="deploy-$NEW_COLOR.tfplan"

    # Apply Terraform configuration
    log_info "Applying Terraform configuration for $NEW_COLOR environment..."
    timeout "$DEPLOYMENT_TIMEOUT" terraform apply "deploy-$NEW_COLOR.tfplan"

    log_success "New environment deployed successfully"
}

# Health check for new environment
health_check_new_environment() {
    log_step "Performing health checks on new environment..."

    # Get new environment endpoints
    local new_lb_dns=$(terraform output -raw "${NEW_COLOR}_load_balancer_dns_name" 2>/dev/null || echo "")

    if [ -z "$new_lb_dns" ]; then
        log_error "Could not get load balancer DNS name for new environment"
        return 1
    fi

    local health_url="http://$new_lb_dns:9650/ext/health"
    local rpc_url="http://$new_lb_dns:9650/ext/bc/C/rpc"

    log_info "Health check URL: $health_url"

    # Wait for health check to pass
    local max_attempts=$((HEALTH_CHECK_TIMEOUT / 10))
    local attempt=1

    while [ $attempt -le $max_attempts ]; do
        log_info "Health check attempt $attempt/$max_attempts..."

        # Check health endpoint
        if curl -f -s "$health_url" >/dev/null; then
            log_info "Health check passed"

            # Test RPC functionality
            local chain_id=$(curl -s -X POST "$rpc_url" \
                -H "Content-Type: application/json" \
                -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' | \
                jq -r '.result' 2>/dev/null || echo "")

            if [ "$chain_id" = "0x1869f" ]; then  # 99999 in hex
                log_success "RPC functionality verified"
                return 0
            else
                log_warning "RPC test failed, chain ID: $chain_id"
            fi
        else
            log_info "Health check failed, retrying..."
        fi

        sleep 10
        ((attempt++))
    done

    log_error "Health checks failed after $max_attempts attempts"
    return 1
}

# Switch traffic to new environment
switch_traffic() {
    log_step "Switching traffic to new environment..."

    # Get load balancer listener ARN
    local lb_arn=$(aws elbv2 describe-load-balancers \
        --names "supernet-$ENVIRONMENT-nlb" \
        --profile "$AWS_PROFILE" \
        --query "LoadBalancers[0].LoadBalancerArn" \
        --output text 2>/dev/null || echo "")

    if [ -z "$lb_arn" ]; then
        log_error "Could not find load balancer"
        return 1
    fi

    local listener_arn=$(aws elbv2 describe-listeners \
        --load-balancer-arn "$lb_arn" \
        --profile "$AWS_PROFILE" \
        --query "Listeners[0].ListenerArn" \
        --output text 2>/dev/null || echo "")

    if [ -z "$listener_arn" ]; then
        log_error "Could not find load balancer listener"
        return 1
    fi

    # Get new target group ARN
    local new_tg_arn=$(get_target_group_arn "$NEW_COLOR")

    if [ -z "$new_tg_arn" ]; then
        log_error "Could not find target group for new environment"
        return 1
    fi

    # Modify listener to point to new target group
    aws elbv2 modify-listener \
        --listener-arn "$listener_arn" \
        --default-actions Type=forward,TargetGroupArn="$new_tg_arn" \
        --profile "$AWS_PROFILE"

    log_success "Traffic switched to new environment"

    # Wait for traffic switch to take effect
    sleep 30

    # Verify traffic switch
    local public_endpoint=$(aws elbv2 describe-load-balancers \
        --load-balancer-arns "$lb_arn" \
        --profile "$AWS_PROFILE" \
        --query "LoadBalancers[0].DNSName" \
        --output text)

    if curl -f -s "http://$public_endpoint:9650/ext/health" >/dev/null; then
        log_success "Traffic switch verified"
        return 0
    else
        log_error "Traffic switch verification failed"
        return 1
    fi
}

# Cleanup old environment
cleanup_old_environment() {
    if [ -z "$CURRENT_COLOR" ]; then
        log_info "No old environment to cleanup (first deployment)"
        return 0
    fi

    log_step "Cleaning up old environment ($CURRENT_COLOR)..."

    # Scale down old environment
    local old_asg_name="supernet-$ENVIRONMENT-$CURRENT_COLOR-asg"

    aws autoscaling update-auto-scaling-group \
        --auto-scaling-group-name "$old_asg_name" \
        --desired-capacity 0 \
        --min-size 0 \
        --profile "$AWS_PROFILE" 2>/dev/null || log_warning "Could not scale down old ASG"

    # Wait for instances to terminate
    log_info "Waiting for old instances to terminate..."
    sleep 60

    # Remove old Terraform state (optional)
    # terraform state rm "module.${CURRENT_COLOR}_environment" 2>/dev/null || true

    log_success "Old environment cleanup completed"
}

# Rollback to previous environment
rollback() {
    if [ -z "$CURRENT_COLOR" ]; then
        log_error "No previous environment to rollback to"
        return 1
    fi

    log_warning "Rolling back to previous environment ($CURRENT_COLOR)..."

    # Get load balancer and listener ARNs
    local lb_arn=$(aws elbv2 describe-load-balancers \
        --names "supernet-$ENVIRONMENT-nlb" \
        --profile "$AWS_PROFILE" \
        --query "LoadBalancers[0].LoadBalancerArn" \
        --output text)

    local listener_arn=$(aws elbv2 describe-listeners \
        --load-balancer-arn "$lb_arn" \
        --profile "$AWS_PROFILE" \
        --query "Listeners[0].ListenerArn" \
        --output text)

    # Get old target group ARN
    local old_tg_arn=$(get_target_group_arn "$CURRENT_COLOR")

    # Switch traffic back
    aws elbv2 modify-listener \
        --listener-arn "$listener_arn" \
        --default-actions Type=forward,TargetGroupArn="$old_tg_arn" \
        --profile "$AWS_PROFILE"

    log_success "Rollback completed"
}

# Monitor deployment
monitor_deployment() {
    log_step "Monitoring deployment..."

    # Monitor for 5 minutes after deployment
    local monitor_duration=300
    local check_interval=30
    local checks=$((monitor_duration / check_interval))

    for i in $(seq 1 $checks); do
        log_info "Monitoring check $i/$checks..."

        # Check health
        if ! health_check_new_environment; then
            log_error "Health check failed during monitoring"
            if [ "$ROLLBACK_ENABLED" = "true" ]; then
                rollback
            fi
            return 1
        fi

        sleep $check_interval
    done

    log_success "Deployment monitoring completed successfully"
}

# Create deployment report
create_deployment_report() {
    local deployment_status="$1"
    local deployment_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    local git_commit=$(git rev-parse HEAD)
    local git_branch=$(git rev-parse --abbrev-ref HEAD)

    cat > "$PROJECT_ROOT/deployment-report-$ENVIRONMENT-$(date +%Y%m%d-%H%M%S).json" << EOF
{
    "deployment": {
        "environment": "$ENVIRONMENT",
        "status": "$deployment_status",
        "timestamp": "$deployment_time",
        "strategy": "blue-green",
        "previous_color": "$CURRENT_COLOR",
        "new_color": "$NEW_COLOR",
        "timeout": "$DEPLOYMENT_TIMEOUT"
    },
    "git": {
        "commit": "$git_commit",
        "branch": "$git_branch"
    },
    "aws": {
        "region": "$AWS_REGION",
        "profile": "$AWS_PROFILE"
    },
    "images": {
        "deployment_image": "$DEPLOYMENT_IMAGE"
    }
}
EOF

    log_success "Deployment report created"
}

# Main deployment function
deploy() {
    log_step "Starting blue/green deployment..."

    # Pre-deployment checks
    check_prerequisites
    get_current_color

    # Build and deploy
    eval $(build_and_push_images)
    deploy_new_environment "$DEPLOYMENT_IMAGE"

    # Health checks
    if ! health_check_new_environment; then
        log_error "Health checks failed"
        if [ "$ROLLBACK_ENABLED" = "true" ]; then
            rollback
        fi
        create_deployment_report "failed"
        exit 1
    fi

    # Switch traffic
    if ! switch_traffic; then
        log_error "Traffic switch failed"
        if [ "$ROLLBACK_ENABLED" = "true" ]; then
            rollback
        fi
        create_deployment_report "failed"
        exit 1
    fi

    # Monitor deployment
    if ! monitor_deployment; then
        create_deployment_report "failed"
        exit 1
    fi

    # Cleanup old environment
    cleanup_old_environment

    create_deployment_report "success"
    log_success "Blue/green deployment completed successfully!"
}

# Main execution
main() {
    print_banner

    case "${1:-}" in
        deploy)
            deploy
            ;;
        rollback)
            check_prerequisites
            get_current_color
            rollback
            ;;
        status)
            check_prerequisites
            get_current_color
            echo "Current deployment status:"
            echo "  Environment: $ENVIRONMENT"
            echo "  Current color: ${CURRENT_COLOR:-none}"
            echo "  Next color: $NEW_COLOR"
            ;;
        health)
            check_prerequisites
            health_check_new_environment
            ;;
        *)
            echo "SuperNet Blue/Green Deployment Script"
            echo ""
            echo "Usage: $0 <command>"
            echo ""
            echo "Commands:"
            echo "  deploy    Perform blue/green deployment"
            echo "  rollback  Rollback to previous environment"
            echo "  status    Show current deployment status"
            echo "  health    Check health of current environment"
            echo ""
            echo "Environment Variables:"
            echo "  ENVIRONMENT              Environment name (default: fuji)"
            echo "  AWS_REGION              AWS region (default: us-west-2)"
            echo "  AWS_PROFILE             AWS profile (default: default)"
            echo "  DEPLOYMENT_TIMEOUT      Deployment timeout (default: 1800s)"
            echo "  HEALTH_CHECK_TIMEOUT    Health check timeout (default: 300s)"
            echo "  ROLLBACK_ENABLED        Enable automatic rollback (default: true)"
            echo ""
            echo "Examples:"
            echo "  $0 deploy                # Deploy new version"
            echo "  $0 rollback              # Rollback to previous"
            echo "  $0 status                # Check status"
            ;;
    esac
}

# Run main function
main "$@"
