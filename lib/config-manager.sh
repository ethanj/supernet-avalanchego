#!/bin/bash

# SuperNet Configuration Manager
# Centralized configuration management with schema validation
# Version: 1.0.0

# Prevent multiple sourcing
if [[ "${SUPERNET_CONFIG_MANAGER_LOADED:-}" == "true" ]]; then
    return 0
fi
export SUPERNET_CONFIG_MANAGER_LOADED="true"

# Source common library
if [[ -z "${SUPERNET_COMMON_LOADED:-}" ]]; then
    # shellcheck source=supernet-common.sh
    source "$(dirname "${BASH_SOURCE[0]}")/supernet-common.sh"
fi

# =============================================================================
# CONFIGURATION CONSTANTS
# =============================================================================

# Configuration paths
export CONFIG_SCHEMA_DIR="$SUPERNET_ROOT/config/schemas"
export CONFIG_TEMPLATES_DIR="$SUPERNET_ROOT/config/templates"
export CONFIG_ENVIRONMENTS_DIR="$SUPERNET_ROOT/config/environments"
export USER_CONFIG_DIR="$HOME/.supernet"

# Schema files
export SUPERNET_CONFIG_SCHEMA="$CONFIG_SCHEMA_DIR/supernet-config.schema.json"
export DOCKER_COMPOSE_SCHEMA="$CONFIG_SCHEMA_DIR/docker-compose.schema.json"
export TERRAFORM_SCHEMA="$CONFIG_SCHEMA_DIR/terraform.schema.json"

# Default configuration files
export DEFAULT_CONFIG_FILE="$SUPERNET_CONFIG_DIR/defaults.conf"
export USER_CONFIG_FILE="$USER_CONFIG_DIR/config"
export ENVIRONMENT_CONFIG_FILE="$SUPERNET_ROOT/.env"

# =============================================================================
# CONFIGURATION VALIDATION
# =============================================================================

# Validate JSON against schema
validate_json_schema() {
    local json_file="$1"
    local schema_file="$2"
    
    if [[ ! -f "$json_file" ]]; then
        log_error "JSON file not found: $json_file"
        return 1
    fi
    
    if [[ ! -f "$schema_file" ]]; then
        log_error "Schema file not found: $schema_file"
        return 1
    fi
    
    # Check if ajv-cli is available for validation
    if command_exists ajv; then
        log_debug "Validating $json_file against schema $schema_file"
        if ajv validate -s "$schema_file" -d "$json_file" >/dev/null 2>&1; then
            log_debug "Schema validation passed"
            return 0
        else
            log_error "Schema validation failed for $json_file"
            ajv validate -s "$schema_file" -d "$json_file"
            return 1
        fi
    else
        # Fallback to basic JSON syntax validation
        if jq empty "$json_file" >/dev/null 2>&1; then
            log_debug "JSON syntax validation passed (schema validation skipped - ajv not available)"
            return 0
        else
            log_error "Invalid JSON syntax in $json_file"
            return 1
        fi
    fi
}

# Validate configuration file
validate_config() {
    local config_file="$1"
    local config_type="${2:-supernet}"
    
    log_info "Validating configuration: $config_file"
    
    case "$config_type" in
        supernet)
            validate_json_schema "$config_file" "$SUPERNET_CONFIG_SCHEMA"
            ;;
        docker-compose)
            validate_json_schema "$config_file" "$DOCKER_COMPOSE_SCHEMA"
            ;;
        terraform)
            validate_json_schema "$config_file" "$TERRAFORM_SCHEMA"
            ;;
        *)
            log_error "Unknown configuration type: $config_type"
            return 1
            ;;
    esac
}

# =============================================================================
# CONFIGURATION LOADING
# =============================================================================

# Load configuration with precedence
load_configuration() {
    local environment="${1:-development}"
    
    log_info "Loading configuration for environment: $environment"
    
    # Load in order of precedence (lowest to highest)
    local config_files=(
        "$DEFAULT_CONFIG_FILE"
        "$CONFIG_ENVIRONMENTS_DIR/$environment.conf"
        "$USER_CONFIG_FILE"
        "$ENVIRONMENT_CONFIG_FILE"
    )
    
    for config_file in "${config_files[@]}"; do
        if [[ -f "$config_file" ]]; then
            log_debug "Loading configuration from: $config_file"
            # shellcheck source=/dev/null
            source "$config_file"
        else
            log_debug "Configuration file not found (skipping): $config_file"
        fi
    done
    
    # Validate loaded configuration
    _validate_loaded_config
    
    log_success "Configuration loaded successfully"
}

# Validate loaded configuration
_validate_loaded_config() {
    log_debug "Validating loaded configuration..."
    
    # Check required variables
    local required_vars=(
        "SUPERNET_NETWORK_ID"
        "SUPERNET_CHAIN_ID"
        "SUPERNET_KV_ADDRESS"
    )
    
    for var in "${required_vars[@]}"; do
        if [[ -z "${!var:-}" ]]; then
            log_error "Required configuration variable not set: $var"
            return 1
        fi
    done
    
    # Validate network ID
    if ! validate_network_id "$SUPERNET_NETWORK_ID"; then
        return 1
    fi
    
    # Validate KV address
    if ! validate_eth_address "$SUPERNET_KV_ADDRESS"; then
        return 1
    fi
    
    log_debug "Configuration validation passed"
}

# =============================================================================
# CONFIGURATION GENERATION
# =============================================================================

# Generate configuration from template
generate_config() {
    local template_name="$1"
    local output_file="$2"
    local environment="${3:-development}"
    
    log_info "Generating configuration from template: $template_name"
    
    local template_file="$CONFIG_TEMPLATES_DIR/$template_name.template"
    
    if [[ ! -f "$template_file" ]]; then
        log_error "Template file not found: $template_file"
        return 1
    fi
    
    # Load environment-specific variables
    load_configuration "$environment"
    
    # Process template with environment substitution
    envsubst < "$template_file" > "$output_file"
    
    # Validate generated configuration
    case "$template_name" in
        supernet-config)
            validate_config "$output_file" "supernet"
            ;;
        docker-compose)
            validate_config "$output_file" "docker-compose"
            ;;
        terraform)
            validate_config "$output_file" "terraform"
            ;;
    esac
    
    log_success "Configuration generated: $output_file"
}

# Generate Docker Compose configuration
generate_docker_compose() {
    local environment="${1:-development}"
    local output_file="${2:-docker-compose.generated.yaml}"
    
    log_info "Generating Docker Compose configuration for $environment"
    
    # Load configuration
    load_configuration "$environment"
    
    # Generate compose file
    cat > "$output_file" << EOF
version: '3.8'

# Generated SuperNet Docker Compose Configuration
# Environment: $environment
# Generated: $(date -u +"%Y-%m-%dT%H:%M:%SZ")

services:
  # LocalNet validators
$(for i in $(seq 1 "${SUPERNET_VALIDATOR_COUNT:-5}"); do
    local port=$((9650 + (i-1)*2))
    local staking_port=$((9651 + (i-1)*2))
    cat << VALIDATOR_EOF
  avalanchego-$i:
    image: \${AVALANCHEGO_IMAGE:-avaplatform/avalanchego:latest}
    container_name: supernet-validator-$i
    ports:
      - "$port:9650"
      - "$staking_port:9651"
    environment:
      - AVALANCHEGO_NETWORK_ID=\${SUPERNET_NETWORK_ID:-99999}
      - AVALANCHEGO_HTTP_HOST=0.0.0.0
    volumes:
      - avalanchego-$i-data:/root/.avalanchego
      - ./genesis:/genesis:ro
    networks:
      - supernet-localnet
    restart: unless-stopped

VALIDATOR_EOF
done)

  # Faucet service
  faucet:
    image: \${FAUCET_IMAGE:-ghcr.io/supernet-org/supernet-faucet:latest}
    container_name: supernet-faucet
    ports:
      - "\${FAUCET_PORT:-3000}:3000"
    environment:
      - RPC_URL=http://avalanchego-1:9650/ext/bc/C/rpc
      - CHAIN_ID=\${SUPERNET_CHAIN_ID:-99999}
      - DRIP_AMOUNT=\${FAUCET_DRIP_AMOUNT:-1000000000000000000}
    networks:
      - supernet-localnet
    restart: unless-stopped

networks:
  supernet-localnet:
    driver: bridge

volumes:
$(for i in $(seq 1 "${SUPERNET_VALIDATOR_COUNT:-5}"); do
    echo "  avalanchego-$i-data:"
    echo "    driver: local"
done)
EOF
    
    log_success "Docker Compose configuration generated: $output_file"
}

# =============================================================================
# CONFIGURATION MANAGEMENT
# =============================================================================

# Create default configuration
create_default_config() {
    local config_file="${1:-$DEFAULT_CONFIG_FILE}"
    
    log_info "Creating default configuration: $config_file"
    
    ensure_dir "$(dirname "$config_file")"
    
    cat > "$config_file" << EOF
# SuperNet Default Configuration
# This file contains default values for all SuperNet components

# Network Configuration
export SUPERNET_NETWORK_ID=99999
export SUPERNET_CHAIN_ID=99999
export SUPERNET_VALIDATOR_COUNT=5
export SUPERNET_KV_ADDRESS=0x0300000000000000000000000000000000000001

# Service Configuration
export FAUCET_PORT=3000
export FAUCET_DRIP_AMOUNT=1000000000000000000
export EXPLORER_PORT=4000
export GRAPHQL_PORT=8080
export PROMETHEUS_PORT=9090
export GRAFANA_PORT=3001

# Docker Images
export AVALANCHEGO_IMAGE=avaplatform/avalanchego:latest
export FAUCET_IMAGE=ghcr.io/supernet-org/supernet-faucet:latest
export BLOCKSCOUT_IMAGE=blockscout/blockscout:latest
export HASURA_IMAGE=hasura/graphql-engine:latest

# Performance Targets
export TARGET_TPS=250
export TARGET_P95_LATENCY_MS=1000
export TARGET_ERROR_RATE_PERCENT=5

# Monitoring Configuration
export PROMETHEUS_SCRAPE_INTERVAL=15s
export GRAFANA_ADMIN_USER=admin
export GRAFANA_ADMIN_PASSWORD=supernet

# Security Configuration
export CORS_ENABLED=true
export CORS_ORIGINS="*"
export RATE_LIMIT_ENABLED=true
export RATE_LIMIT_RPM=100

# Development Configuration
export LOG_LEVEL=info
export DEBUG_MODE=false
export ENABLE_PROFILING=false
EOF
    
    log_success "Default configuration created: $config_file"
}

# Create environment-specific configuration
create_environment_config() {
    local environment="$1"
    local config_file="$CONFIG_ENVIRONMENTS_DIR/$environment.conf"
    
    log_info "Creating environment configuration: $environment"
    
    ensure_dir "$CONFIG_ENVIRONMENTS_DIR"
    
    case "$environment" in
        development)
            cat > "$config_file" << EOF
# SuperNet Development Environment Configuration

# Development overrides
export LOG_LEVEL=debug
export DEBUG_MODE=true
export ENABLE_PROFILING=true

# Relaxed security for development
export CORS_ORIGINS="*"
export RATE_LIMIT_ENABLED=false

# Development service ports
export FAUCET_PORT=3000
export EXPLORER_PORT=4000
export GRAPHQL_PORT=8080
EOF
            ;;
        staging)
            cat > "$config_file" << EOF
# SuperNet Staging Environment Configuration

# Staging overrides
export LOG_LEVEL=info
export DEBUG_MODE=false

# Staging security
export CORS_ORIGINS="https://staging.supernet.io"
export RATE_LIMIT_ENABLED=true
export RATE_LIMIT_RPM=200

# Staging performance targets
export TARGET_TPS=300
export TARGET_P95_LATENCY_MS=800
EOF
            ;;
        production)
            cat > "$config_file" << EOF
# SuperNet Production Environment Configuration

# Production overrides
export LOG_LEVEL=warn
export DEBUG_MODE=false
export ENABLE_PROFILING=false

# Production security
export CORS_ORIGINS="https://supernet.io"
export RATE_LIMIT_ENABLED=true
export RATE_LIMIT_RPM=500

# Production performance targets
export TARGET_TPS=500
export TARGET_P95_LATENCY_MS=500
export TARGET_ERROR_RATE_PERCENT=1

# Production monitoring
export PROMETHEUS_RETENTION=30d
export GRAFANA_ADMIN_PASSWORD_FILE=/run/secrets/grafana_password
EOF
            ;;
        *)
            log_error "Unknown environment: $environment"
            return 1
            ;;
    esac
    
    log_success "Environment configuration created: $config_file"
}

# =============================================================================
# CONFIGURATION UTILITIES
# =============================================================================

# Show current configuration
show_config() {
    local filter="${1:-}"
    
    log_info "Current SuperNet configuration:"
    
    # Get all SUPERNET_ variables
    local config_vars
    config_vars=$(env | grep "^SUPERNET_" | sort)
    
    if [[ -n "$filter" ]]; then
        config_vars=$(echo "$config_vars" | grep -i "$filter")
    fi
    
    echo "$config_vars" | while IFS='=' read -r key value; do
        echo "  $key = $value"
    done
}

# Export configuration to file
export_config() {
    local output_file="$1"
    local format="${2:-env}"
    
    log_info "Exporting configuration to: $output_file"
    
    case "$format" in
        env)
            env | grep "^SUPERNET_" | sort > "$output_file"
            ;;
        json)
            {
                echo "{"
                env | grep "^SUPERNET_" | sort | while IFS='=' read -r key value; do
                    echo "  \"$key\": \"$value\","
                done | sed '$ s/,$//'
                echo "}"
            } > "$output_file"
            ;;
        yaml)
            {
                echo "# SuperNet Configuration Export"
                echo "# Generated: $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
                echo ""
                env | grep "^SUPERNET_" | sort | while IFS='=' read -r key value; do
                    echo "$key: \"$value\""
                done
            } > "$output_file"
            ;;
        *)
            log_error "Unknown export format: $format"
            return 1
            ;;
    esac
    
    log_success "Configuration exported to: $output_file"
}

# =============================================================================
# INITIALIZATION
# =============================================================================

# Initialize configuration manager
init_config_manager() {
    log_debug "Initializing configuration manager..."
    
    # Create necessary directories
    ensure_dir "$CONFIG_SCHEMA_DIR"
    ensure_dir "$CONFIG_TEMPLATES_DIR"
    ensure_dir "$CONFIG_ENVIRONMENTS_DIR"
    ensure_dir "$USER_CONFIG_DIR"
    
    # Create default configuration if it doesn't exist
    if [[ ! -f "$DEFAULT_CONFIG_FILE" ]]; then
        create_default_config
    fi
    
    # Create environment configurations if they don't exist
    local environments=("development" "staging" "production")
    for env in "${environments[@]}"; do
        local env_config="$CONFIG_ENVIRONMENTS_DIR/$env.conf"
        if [[ ! -f "$env_config" ]]; then
            create_environment_config "$env"
        fi
    done
    
    log_debug "Configuration manager initialized"
}

# Auto-initialize if not disabled
if [[ "${SUPERNET_NO_AUTO_INIT:-}" != "true" ]]; then
    init_config_manager
fi
