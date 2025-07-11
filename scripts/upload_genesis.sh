#!/bin/bash

# SuperNet Genesis Upload Script
# Uploads genesis file to S3 for public access and AWS DevNet deployment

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
GENESIS_FILE="$PROJECT_ROOT/genesis/genesis.json"
S3_BUCKET="supernet-genesis"
S3_KEY="phase1.json"
S3_URL="s3://$S3_BUCKET/$S3_KEY"
PUBLIC_URL="https://$S3_BUCKET.s3.amazonaws.com/$S3_KEY"

# AWS CLI configuration
AWS_REGION="${AWS_REGION:-us-west-2}"
AWS_PROFILE="${AWS_PROFILE:-default}"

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
  
  🚀 Genesis Upload to S3
  📦 Static Genesis Distribution
EOF
    echo -e "${NC}"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check required tools
    local required_tools=("aws" "jq" "curl")
    for tool in "${required_tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            log_error "$tool is required but not installed"
            exit 1
        fi
    done
    
    # Check AWS CLI configuration
    if ! aws sts get-caller-identity --profile "$AWS_PROFILE" &> /dev/null; then
        log_error "AWS CLI not configured or invalid credentials"
        log_info "Run: aws configure --profile $AWS_PROFILE"
        exit 1
    fi
    
    # Check if genesis file exists
    if [ ! -f "$GENESIS_FILE" ]; then
        log_error "Genesis file not found: $GENESIS_FILE"
        log_info "Generate genesis file first with: ./scripts/genesis_kv.py"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Validate genesis file
validate_genesis() {
    log_info "Validating genesis file..."
    
    # Check if file is valid JSON
    if ! jq empty "$GENESIS_FILE" 2>/dev/null; then
        log_error "Genesis file is not valid JSON"
        exit 1
    fi
    
    # Check required fields
    local required_fields=("config" "alloc" "difficulty" "gasLimit")
    for field in "${required_fields[@]}"; do
        if ! jq -e ".$field" "$GENESIS_FILE" >/dev/null; then
            log_error "Genesis file missing required field: $field"
            exit 1
        fi
    done
    
    # Check KV precompile configuration
    if ! jq -e '.config.precompiles."0x0300000000000000000000000000000000000001"' "$GENESIS_FILE" >/dev/null; then
        log_error "Genesis file missing KV precompile configuration"
        exit 1
    fi
    
    # Get file size and hash
    local file_size=$(stat -f%z "$GENESIS_FILE" 2>/dev/null || stat -c%s "$GENESIS_FILE")
    local file_hash=$(sha256sum "$GENESIS_FILE" | cut -d' ' -f1)
    
    log_success "Genesis file validation passed"
    log_info "File size: $file_size bytes"
    log_info "SHA256: $file_hash"
}

# Create S3 bucket if it doesn't exist
create_s3_bucket() {
    log_info "Checking S3 bucket: $S3_BUCKET"
    
    if aws s3api head-bucket --bucket "$S3_BUCKET" --profile "$AWS_PROFILE" 2>/dev/null; then
        log_info "S3 bucket already exists"
    else
        log_info "Creating S3 bucket: $S3_BUCKET"
        
        if [ "$AWS_REGION" = "us-east-1" ]; then
            aws s3api create-bucket \
                --bucket "$S3_BUCKET" \
                --profile "$AWS_PROFILE"
        else
            aws s3api create-bucket \
                --bucket "$S3_BUCKET" \
                --region "$AWS_REGION" \
                --create-bucket-configuration LocationConstraint="$AWS_REGION" \
                --profile "$AWS_PROFILE"
        fi
        
        log_success "S3 bucket created successfully"
    fi
    
    # Configure bucket for public read access
    log_info "Configuring bucket policy for public read access..."
    
    cat > /tmp/bucket-policy.json << EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "PublicReadGetObject",
            "Effect": "Allow",
            "Principal": "*",
            "Action": "s3:GetObject",
            "Resource": "arn:aws:s3:::$S3_BUCKET/*"
        }
    ]
}
EOF
    
    aws s3api put-bucket-policy \
        --bucket "$S3_BUCKET" \
        --policy file:///tmp/bucket-policy.json \
        --profile "$AWS_PROFILE"
    
    # Disable block public access
    aws s3api put-public-access-block \
        --bucket "$S3_BUCKET" \
        --public-access-block-configuration \
        "BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false" \
        --profile "$AWS_PROFILE"
    
    rm /tmp/bucket-policy.json
    log_success "Bucket policy configured for public access"
}

# Upload genesis file to S3
upload_genesis() {
    log_info "Uploading genesis file to S3..."
    
    # Calculate file hash for integrity check
    local file_hash=$(sha256sum "$GENESIS_FILE" | cut -d' ' -f1)
    
    # Upload with metadata
    aws s3 cp "$GENESIS_FILE" "$S3_URL" \
        --profile "$AWS_PROFILE" \
        --metadata "sha256=$file_hash,version=phase1,network=localnet" \
        --content-type "application/json" \
        --cache-control "public, max-age=3600"
    
    log_success "Genesis file uploaded successfully"
    log_info "S3 URL: $S3_URL"
    log_info "Public URL: $PUBLIC_URL"
}

# Verify upload
verify_upload() {
    log_info "Verifying upload..."
    
    # Check if file exists in S3
    if aws s3api head-object --bucket "$S3_BUCKET" --key "$S3_KEY" --profile "$AWS_PROFILE" >/dev/null; then
        log_success "File exists in S3"
    else
        log_error "File not found in S3"
        exit 1
    fi
    
    # Download and compare
    local temp_file="/tmp/genesis-downloaded.json"
    aws s3 cp "$S3_URL" "$temp_file" --profile "$AWS_PROFILE"
    
    if cmp -s "$GENESIS_FILE" "$temp_file"; then
        log_success "File integrity verified"
    else
        log_error "File integrity check failed"
        exit 1
    fi
    
    rm "$temp_file"
    
    # Test public access
    log_info "Testing public access..."
    if curl -f -s "$PUBLIC_URL" >/dev/null; then
        log_success "Public access verified"
    else
        log_error "Public access failed"
        exit 1
    fi
}

# Create version manifest
create_manifest() {
    log_info "Creating version manifest..."
    
    local file_hash=$(sha256sum "$GENESIS_FILE" | cut -d' ' -f1)
    local file_size=$(stat -f%z "$GENESIS_FILE" 2>/dev/null || stat -c%s "$GENESIS_FILE")
    local upload_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    
    cat > /tmp/manifest.json << EOF
{
    "version": "phase1",
    "network": "localnet",
    "genesis": {
        "url": "$PUBLIC_URL",
        "sha256": "$file_hash",
        "size": $file_size,
        "uploaded": "$upload_time"
    },
    "precompiles": {
        "kvstore": {
            "address": "0x0300000000000000000000000000000000000001",
            "enabled": true
        }
    },
    "network_config": {
        "chain_id": 99999,
        "validators": 5,
        "consensus": "avalanche"
    }
}
EOF
    
    # Upload manifest
    aws s3 cp /tmp/manifest.json "s3://$S3_BUCKET/manifest.json" \
        --profile "$AWS_PROFILE" \
        --content-type "application/json" \
        --cache-control "public, max-age=300"
    
    rm /tmp/manifest.json
    log_success "Version manifest created"
}

# Display summary
display_summary() {
    log_info "Upload completed successfully!"
    echo ""
    echo "📋 Genesis File Information:"
    echo "  • Local File: $GENESIS_FILE"
    echo "  • S3 URL: $S3_URL"
    echo "  • Public URL: $PUBLIC_URL"
    echo "  • Manifest: https://$S3_BUCKET.s3.amazonaws.com/manifest.json"
    echo ""
    echo "🔧 Usage Examples:"
    echo "  • Download: curl -o genesis.json $PUBLIC_URL"
    echo "  • Terraform: genesis_s3_url = \"$S3_URL\""
    echo "  • Docker: -v genesis.json:/genesis/genesis.json"
    echo ""
    echo "🌐 Public Access:"
    echo "  • Anyone can download the genesis file"
    echo "  • Use in AWS DevNet deployment"
    echo "  • Reference in documentation"
}

# Main execution
main() {
    print_banner
    
    case "${1:-}" in
        upload)
            check_prerequisites
            validate_genesis
            create_s3_bucket
            upload_genesis
            verify_upload
            create_manifest
            display_summary
            ;;
        verify)
            check_prerequisites
            verify_upload
            ;;
        download)
            local output_file="${2:-genesis-downloaded.json}"
            log_info "Downloading genesis file..."
            curl -o "$output_file" "$PUBLIC_URL"
            log_success "Downloaded to: $output_file"
            ;;
        info)
            log_info "Genesis file information:"
            echo "  • Public URL: $PUBLIC_URL"
            echo "  • Manifest: https://$S3_BUCKET.s3.amazonaws.com/manifest.json"
            if command -v curl >/dev/null; then
                echo ""
                echo "📋 Current Manifest:"
                curl -s "https://$S3_BUCKET.s3.amazonaws.com/manifest.json" | jq . 2>/dev/null || echo "Manifest not available"
            fi
            ;;
        *)
            echo "SuperNet Genesis Upload Script"
            echo ""
            echo "Usage: $0 <command> [options]"
            echo ""
            echo "Commands:"
            echo "  upload    Upload genesis file to S3"
            echo "  verify    Verify existing upload"
            echo "  download  Download genesis file from S3"
            echo "  info      Show genesis file information"
            echo ""
            echo "Environment Variables:"
            echo "  AWS_REGION   AWS region (default: us-west-2)"
            echo "  AWS_PROFILE  AWS profile (default: default)"
            echo ""
            echo "Examples:"
            echo "  $0 upload                    # Upload genesis to S3"
            echo "  $0 verify                    # Verify upload integrity"
            echo "  $0 download genesis.json     # Download to local file"
            echo "  $0 info                      # Show file information"
            ;;
    esac
}

# Run main function
main "$@"
