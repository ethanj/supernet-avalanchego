#!/bin/bash

# SuperNet Common Library
# Shared functions and utilities for all SuperNet scripts
# Version: 1.0.0

# Prevent multiple sourcing
if [[ "${SUPERNET_COMMON_LOADED:-}" == "true" ]]; then
    return 0
fi
export SUPERNET_COMMON_LOADED="true"

# =============================================================================
# CONFIGURATION AND CONSTANTS
# =============================================================================

# Script metadata
export SUPERNET_VERSION="1.0.0-phase1"
export SUPERNET_CLI_VERSION="1.0.0"

# Colors for output
export RED='\033[0;31m'
export GREEN='\033[0;32m'
export YELLOW='\033[1;33m'
export BLUE='\033[0;34m'
export PURPLE='\033[0;35m'
export CYAN='\033[0;36m'
export WHITE='\033[1;37m'
export NC='\033[0m' # No Color

# Logging levels
export LOG_LEVEL_ERROR=1
export LOG_LEVEL_WARN=2
export LOG_LEVEL_INFO=3
export LOG_LEVEL_DEBUG=4

# Default log level
export SUPERNET_LOG_LEVEL="${SUPERNET_LOG_LEVEL:-$LOG_LEVEL_INFO}"

# Project paths
export SUPERNET_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export SUPERNET_SCRIPTS_DIR="$SUPERNET_ROOT/scripts"
export SUPERNET_LIB_DIR="$SUPERNET_ROOT/lib"
export SUPERNET_CONFIG_DIR="$SUPERNET_ROOT/config"
export SUPERNET_COMPOSE_DIR="$SUPERNET_ROOT/compose"

# Default configuration
export SUPERNET_NETWORK_ID="${SUPERNET_NETWORK_ID:-99999}"
export SUPERNET_CHAIN_ID="${SUPERNET_CHAIN_ID:-99999}"
export SUPERNET_KV_ADDRESS="${SUPERNET_KV_ADDRESS:-0x0300000000000000000000000000000000000001}"

# =============================================================================
# LOGGING FUNCTIONS
# =============================================================================

# Log with timestamp and level
_log() {
    local level="$1"
    local level_num="$2"
    local color="$3"
    local message="$4"

    if [[ $level_num -le $SUPERNET_LOG_LEVEL ]]; then
        echo -e "${color}[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $message${NC}" >&2
    fi
}

# Logging functions
log_error() {
    _log "ERROR" $LOG_LEVEL_ERROR "$RED" "❌ $1"
}

log_warn() {
    _log "WARN" $LOG_LEVEL_WARN "$YELLOW" "⚠️  $1"
}

log_info() {
    _log "INFO" $LOG_LEVEL_INFO "$BLUE" "ℹ️  $1"
}

log_success() {
    _log "INFO" $LOG_LEVEL_INFO "$GREEN" "✅ $1"
}

log_debug() {
    _log "DEBUG" $LOG_LEVEL_DEBUG "$CYAN" "🔍 $1"
}

log_step() {
    _log "INFO" $LOG_LEVEL_INFO "$PURPLE" "🔄 $1"
}

# =============================================================================
# ERROR HANDLING
# =============================================================================

# Error handling with cleanup
supernet_error_handler() {
    local exit_code=$?
    local line_number=$1

    log_error "Script failed at line $line_number with exit code $exit_code"

    # Call cleanup function if it exists
    if declare -f cleanup >/dev/null; then
        log_info "Running cleanup..."
        cleanup
    fi

    exit $exit_code
}

# Set up error handling
setup_error_handling() {
    set -eE
    trap 'supernet_error_handler $LINENO' ERR
}

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check if port is available
port_available() {
    local port="$1"
    ! lsof -i ":$port" >/dev/null 2>&1
}

# Wait for service to be ready
wait_for_service() {
    local url="$1"
    local timeout="${2:-60}"
    local interval="${3:-2}"
    local service_name="${4:-Service}"

    log_info "Waiting for $service_name at $url (timeout: ${timeout}s)"

    local elapsed=0
    local last_error=""

    while [[ $elapsed -lt $timeout ]]; do
        # Try to connect with more detailed error handling
        local curl_output
        if curl_output=$(curl -f -s --max-time 5 --connect-timeout 3 "$url" 2>&1); then
            log_success "$service_name is ready at $url"
            return 0
        else
            last_error="$curl_output"
        fi

        sleep $interval
        elapsed=$((elapsed + interval))

        # Show progress every 10 seconds with more detail
        if [[ $((elapsed % 10)) -eq 0 ]]; then
            log_debug "Still waiting for $service_name... (${elapsed}s elapsed)"
            if [[ -n "$last_error" && $elapsed -gt 20 ]]; then
                log_debug "Last error: $(echo "$last_error" | head -1)"
            fi
        fi
    done

    log_error "$service_name at $url failed to become ready within ${timeout}s"
    if [[ -n "$last_error" ]]; then
        log_error "Last error: $(echo "$last_error" | head -1)"
    fi
    return 1
}

# Check prerequisites
check_prerequisites() {
    local required_commands=("$@")
    local missing_commands=()

    log_info "Checking prerequisites..."

    for cmd in "${required_commands[@]}"; do
        if ! command_exists "$cmd"; then
            missing_commands+=("$cmd")
        fi
    done

    if [[ ${#missing_commands[@]} -gt 0 ]]; then
        log_error "Missing required commands: ${missing_commands[*]}"
        log_info "Please install the missing commands and try again"
        return 1
    fi

    log_success "All prerequisites satisfied"
    return 0
}

# =============================================================================
# DOCKER OPERATIONS
# =============================================================================

# Check if Docker is running
docker_check() {
    if ! command_exists docker; then
        log_error "Docker is not installed"
        return 1
    fi

    if ! docker info >/dev/null 2>&1; then
        log_error "Docker daemon is not running"
        return 1
    fi

    return 0
}

# Docker Compose wrapper with error handling
docker_compose() {
    local compose_file="$1"
    shift

    if [[ ! -f "$compose_file" ]]; then
        log_error "Docker Compose file not found: $compose_file"
        return 1
    fi

    log_debug "Running: docker-compose -f $compose_file $*"
    docker-compose -f "$compose_file" "$@"
}

# Wait for Docker Compose service to be healthy
wait_for_compose_service() {
    local compose_file="$1"
    local service_name="$2"
    local timeout="${3:-60}"

    log_info "Waiting for service '$service_name' to be healthy"

    local elapsed=0
    while [[ $elapsed -lt $timeout ]]; do
        local health_status
        health_status=$(docker-compose -f "$compose_file" ps -q "$service_name" | xargs docker inspect --format='{{.State.Health.Status}}' 2>/dev/null || echo "unknown")

        if [[ "$health_status" == "healthy" ]]; then
            log_success "Service '$service_name' is healthy"
            return 0
        fi

        sleep 2
        elapsed=$((elapsed + 2))
    done

    log_error "Service '$service_name' failed to become healthy within ${timeout}s"
    return 1
}

# =============================================================================
# CONFIGURATION MANAGEMENT
# =============================================================================

# Load configuration file
load_config() {
    local config_file="$1"

    if [[ -f "$config_file" ]]; then
        log_debug "Loading configuration from $config_file"
        # shellcheck source=/dev/null
        source "$config_file"
    else
        log_debug "Configuration file not found: $config_file"
    fi
}

# Get configuration value with default
get_config() {
    local key="$1"
    local default_value="$2"
    local value

    # Try environment variable first
    value="${!key:-}"

    # Use default if not set
    if [[ -z "$value" ]]; then
        value="$default_value"
    fi

    echo "$value"
}

# =============================================================================
# FILE OPERATIONS
# =============================================================================

# Ensure directory exists
ensure_dir() {
    local dir="$1"

    if [[ ! -d "$dir" ]]; then
        log_debug "Creating directory: $dir"
        mkdir -p "$dir"
    fi
}

# Backup file with timestamp
backup_file() {
    local file="$1"

    if [[ -f "$file" ]]; then
        local backup_file="${file}.backup.$(date +%Y%m%d_%H%M%S)"
        log_debug "Backing up $file to $backup_file"
        cp "$file" "$backup_file"
    fi
}

# =============================================================================
# NETWORK OPERATIONS
# =============================================================================

# Check if URL is accessible
url_accessible() {
    local url="$1"
    local timeout="${2:-10}"
    local retries="${3:-1}"

    for ((i=1; i<=retries; i++)); do
        if curl -f -s --max-time "$timeout" --connect-timeout 3 "$url" >/dev/null 2>&1; then
            return 0
        fi

        # Wait a bit between retries (except for the last attempt)
        if [[ $i -lt $retries ]]; then
            sleep 1
        fi
    done

    return 1
}

# Enhanced health check with detailed diagnostics
health_check_detailed() {
    local url="$1"
    local service_name="${2:-Service}"
    local timeout="${3:-10}"

    log_info "Performing detailed health check for $service_name..."

    # Extract host and port from URL
    local host=$(echo "$url" | sed -E 's|^https?://([^:/]+).*|\1|')
    local port=$(echo "$url" | sed -E 's|^https?://[^:]+:([0-9]+).*|\1|')

    # If no port specified, use defaults
    if [[ "$port" == "$url" ]]; then
        if [[ "$url" =~ ^https:// ]]; then
            port=443
        else
            port=80
        fi
    fi

    # Check if port is listening
    if ! nc -z "$host" "$port" 2>/dev/null; then
        log_error "$service_name: Port $port is not listening on $host"
        return 1
    fi

    # Check HTTP response
    local http_code
    http_code=$(curl -s -o /dev/null -w "%{http_code}" --max-time "$timeout" --connect-timeout 3 "$url" 2>/dev/null)

    if [[ "$http_code" == "200" ]]; then
        log_success "$service_name: HTTP 200 OK"
        return 0
    elif [[ "$http_code" == "000" ]]; then
        log_error "$service_name: Connection failed (timeout or connection refused)"
        return 1
    else
        log_warn "$service_name: HTTP $http_code (not 200 OK)"
        return 1
    fi
}

# Get available port starting from given port
get_available_port() {
    local start_port="$1"
    local port="$start_port"

    while ! port_available "$port"; do
        port=$((port + 1))
    done

    echo "$port"
}

# =============================================================================
# VALIDATION FUNCTIONS
# =============================================================================

# Validate network ID
validate_network_id() {
    local network_id="$1"

    if [[ ! "$network_id" =~ ^[0-9]+$ ]]; then
        log_error "Invalid network ID: $network_id (must be numeric)"
        return 1
    fi

    return 0
}

# Validate Ethereum address
validate_eth_address() {
    local address="$1"

    if [[ ! "$address" =~ ^0x[a-fA-F0-9]{40}$ ]]; then
        log_error "Invalid Ethereum address: $address"
        return 1
    fi

    return 0
}

# =============================================================================
# BANNER AND HELP FUNCTIONS
# =============================================================================

# Print SuperNet banner
print_supernet_banner() {
    echo -e "${PURPLE}"
    cat << 'EOF'
   ____                       _   _      _
  / ___| _   _ _ __   ___ _ __| \ | | ___| |_
  \___ \| | | | '_ \ / _ \ '__|  \| |/ _ \ __|
   ___) | |_| | |_) |  __/ |  | |\  |  __/ |_
  |____/ \__,_| .__/ \___|_|  |_| \_|\___|\__|
              |_|
EOF
    echo -e "${NC}"
    echo -e "${WHITE}SuperNet Phase 1 - Unified CLI v${SUPERNET_CLI_VERSION}${NC}"
    echo ""
}

# Print section header
print_section() {
    local title="$1"
    echo -e "${CYAN}━━━ $title ━━━${NC}"
}

# =============================================================================
# INITIALIZATION
# =============================================================================

# Initialize common library
init_supernet_common() {
    # Set up error handling
    setup_error_handling

    # Load default configuration
    load_config "$SUPERNET_CONFIG_DIR/defaults.conf"

    # Load user configuration if exists
    load_config "$HOME/.supernet/config"

    log_debug "SuperNet common library initialized"
}

# Auto-initialize if not disabled
if [[ "${SUPERNET_NO_AUTO_INIT:-}" != "true" ]]; then
    init_supernet_common
fi
