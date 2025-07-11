#!/bin/bash

# SuperNet CLI - Development Commands
# Development support functionality

# =============================================================================
# DEV HELP
# =============================================================================

dev_help() {
    print_supernet_banner

    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME dev <subcommand> [options]

${WHITE}SUBCOMMANDS${NC}
    ${CYAN}setup${NC}       Setup development environment
    ${CYAN}demo${NC}        Generate and run demos
    ${CYAN}build${NC}       Build project components

${WHITE}SETUP OPTIONS${NC}
    --full          Complete development setup (default)
    --tools         Install development tools only
    --env           Setup environment only
    --genesis       Generate genesis file
    --production    Setup for production environment
    --staging       Setup for staging environment
    --development   Setup for development environment (default)

${WHITE}DEMO OPTIONS${NC}
    --generate      Generate demo artifacts
    --record        Record demo session
    --artifacts     Create demo artifacts only

${WHITE}BUILD OPTIONS${NC}
    --local         Build locally
    --docker        Build Docker images
    --clean         Clean build artifacts

${WHITE}EXAMPLES${NC}
    $CLI_NAME dev setup                    # Complete dev setup
    $CLI_NAME dev setup --tools            # Install tools only
    $CLI_NAME dev demo --generate          # Generate demo
    $CLI_NAME dev build --local            # Local build

EOF
}

# =============================================================================
# DEV SETUP
# =============================================================================

dev_setup() {
    local setup_full=true
    local setup_tools=false
    local setup_env=false
    local setup_genesis=false
    local environment="development"

    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --full)
                setup_full=true
                shift
                ;;
            --tools)
                setup_full=false
                setup_tools=true
                shift
                ;;
            --env)
                setup_full=false
                setup_env=true
                shift
                ;;
            --genesis)
                setup_full=false
                setup_genesis=true
                shift
                ;;
            --production)
                environment="production"
                shift
                ;;
            --staging)
                environment="staging"
                shift
                ;;
            --development)
                environment="development"
                shift
                ;;
            --help|-h)
                dev_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    log_step "Setting up $environment environment..."

    if [[ "$setup_full" == "true" ]]; then
        _setup_development_tools
        _setup_development_environment "$environment"
        _setup_genesis_files
        _validate_setup
        _show_setup_summary "$environment"
    else
        if [[ "$setup_tools" == "true" ]]; then
            _setup_development_tools
        fi
        if [[ "$setup_env" == "true" ]]; then
            _setup_development_environment "$environment"
        fi
        if [[ "$setup_genesis" == "true" ]]; then
            _setup_genesis_files
        fi
    fi

    log_success "Development environment setup completed"
}

# Setup development tools
_setup_development_tools() {
    log_info "Setting up development tools..."

    # Check prerequisites first
    local dev_tools=("docker" "docker-compose" "git" "curl" "jq")
    check_prerequisites "${dev_tools[@]}"

    # Check if LocalStack is running
    if url_accessible "http://localhost:4566/_localstack/health" 5; then
        log_success "LocalStack is running"
    else
        log_warn "LocalStack is not running"
        log_info "Starting LocalStack..."

        local localstack_compose="docker-compose.localstack.yml"
        if [[ -f "$localstack_compose" ]]; then
            docker-compose -f "$localstack_compose" up -d
            log_info "Waiting for LocalStack to be ready..."
            if wait_for_service "http://localhost:4566/_localstack/health" 60; then
                log_success "LocalStack is ready"
            else
                log_warn "LocalStack may still be starting"
            fi
        else
            log_warn "LocalStack compose file not found: $localstack_compose"
        fi
    fi

    # Check if infrastructure is deployed
    if [[ -f "infra/localstack/terraform.tfstate" ]]; then
        log_success "Infrastructure appears to be deployed"
    else
        log_warn "Infrastructure not found"
        log_info "Deploying infrastructure..."

        if [[ -d "infra/localstack" ]]; then
            cd "infra/localstack"
            if command_exists terraform; then
                terraform init -upgrade
                terraform apply -auto-approve
                cd "$SUPERNET_ROOT"
                log_success "Infrastructure deployed"
            else
                log_error "Terraform not found - skipping infrastructure deployment"
                cd "$SUPERNET_ROOT"
            fi
        else
            log_warn "Infrastructure directory not found: infra/localstack"
        fi
    fi

    log_success "Development tools setup completed"
}

# Setup development environment
_setup_development_environment() {
    local environment="${1:-development}"

    log_info "Setting up $environment environment..."

    # Create necessary directories
    ensure_dir "$HOME/.supernet"
    ensure_dir "$SUPERNET_CONFIG_DIR"

    # Handle environment file setup
    _setup_environment_file "$environment"

    # Install dependencies if needed
    _install_dependencies

    # Create default configuration if it doesn't exist
    local config_file="$HOME/.supernet/config"
    if [[ ! -f "$config_file" ]]; then
        cat > "$config_file" << EOF
# SuperNet CLI Configuration
SUPERNET_LOG_LEVEL=$LOG_LEVEL_INFO
SUPERNET_NETWORK_ID=99999
SUPERNET_CHAIN_ID=99999
SUPERNET_KV_ADDRESS=0x0300000000000000000000000000000000000001
EOF
        log_info "Created default configuration: $config_file"
    fi

    log_success "Development environment setup completed"
}

# Setup environment file based on target environment
_setup_environment_file() {
    local environment="$1"

    case "$environment" in
        production)
            log_info "Setting up production environment..."
            if [[ -f ".env.production" ]]; then
                cp .env.production .env
                log_success "Copied .env.production to .env"
            else
                log_error ".env.production not found"
                log_info "Please create .env.production with your production settings"
                return 1
            fi
            ;;
        staging)
            log_info "Setting up staging environment..."
            if [[ -f ".env.staging" ]]; then
                cp .env.staging .env
                log_success "Copied .env.staging to .env"
            else
                log_error ".env.staging not found"
                log_info "Please create .env.staging with your staging settings"
                return 1
            fi
            ;;
        development|*)
            log_info "Setting up local development environment..."
            if [[ -f ".env.local" ]]; then
                cp .env.local .env
                log_success "Copied .env.local to .env"
            elif [[ -f ".env.sample" ]]; then
                cp .env.sample .env
                log_success "Copied .env.sample to .env"
            else
                log_warn "No environment template found (.env.local or .env.sample)"
            fi
            ;;
    esac
}

# Install project dependencies
_install_dependencies() {
    log_info "Checking project dependencies..."

    # Install Node.js dependencies if needed
    if [[ -f "package.json" && ! -d "node_modules" ]]; then
        log_info "Installing Node.js dependencies..."
        if command_exists npm; then
            npm install
            log_success "Node.js dependencies installed"
        else
            log_warn "npm not found - skipping Node.js dependencies"
        fi
    fi

    # Setup Python environment if needed
    if [[ -f "pyproject.toml" && ! -d ".venv" ]]; then
        log_info "Setting up Python environment..."
        if command_exists uv; then
            uv sync
            log_success "Python environment setup completed"
        else
            log_warn "uv not found - skipping Python environment setup"
        fi
    fi
}

# Setup genesis files
_setup_genesis_files() {
    log_info "Setting up genesis files..."

    # Check if genesis already exists
    if [[ -f "$SUPERNET_ROOT/genesis/genesis.json" ]]; then
        log_info "Genesis file already exists"
        return 0
    fi

    # Create genesis directory
    ensure_dir "$SUPERNET_ROOT/genesis"

    # Generate genesis using Python script
    local genesis_script="$SUPERNET_ROOT/scripts/genesis_kv.py"
    if [[ -f "$genesis_script" ]]; then
        log_info "Generating genesis file..."
        cd "$SUPERNET_ROOT"

        # Try different Python execution methods
        if command_exists python3; then
            python3 "$genesis_script" -o genesis
        elif command_exists uv; then
            uv run "$genesis_script" -o genesis
        else
            log_error "No Python interpreter found"
            return 1
        fi

        log_success "Genesis files generated"
    else
        log_error "Genesis script not found: $genesis_script"
        return 1
    fi

    log_success "Genesis files setup completed"
}

# Validate setup
_validate_setup() {
    log_info "Validating setup..."

    # Set AWS region for LocalStack
    export AWS_DEFAULT_REGION=us-east-1

    # Run validation script if available
    local validation_script="$SUPERNET_ROOT/scripts/validate_sprint4.py"
    if [[ -f "$validation_script" ]]; then
        if command_exists python3 && python3 -m pip show requests >/dev/null 2>&1; then
            python3 "$validation_script" --environment localstack
        elif command_exists uv; then
            uv run "$validation_script" --environment localstack
        else
            log_warn "Cannot run validation - Python dependencies not available"
        fi
    else
        log_warn "Validation script not found: $validation_script"
    fi

    log_success "Setup validation completed"
}

# Show setup completion summary
_show_setup_summary() {
    local environment="${1:-development}"

    echo ""
    log_success "Setup complete!"
    echo ""
    print_section "Quick Start"
    echo "   • LocalStack UI: http://localhost:4566"
    echo "   • LocalStack Health: http://localhost:4566/_localstack/health"
    echo "   • S3 Genesis: s3://supernet-genesis-local/phase1.json"
    echo "   • RPC Endpoint: http://localhost:9650/ext/bc/C/rpc"
    echo ""
    print_section "Next Steps"
    echo "   1. Start infrastructure: $CLI_NAME infra start"
    echo "   2. Check configuration: cat .env"
    echo "   3. Run tests: $CLI_NAME test smoke"
    echo ""
    print_section "Tips"
    echo "   • Use '$CLI_NAME dev setup --production' for production config"
    echo "   • Use '$CLI_NAME dev setup --staging' for staging config"
    echo "   • LocalStack persists data in ./localstack-data/"
    echo ""
}

# =============================================================================
# DEV DEMO
# =============================================================================

dev_demo() {
    local generate_demo=false
    local record_demo=false
    local artifacts_only=false

    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --generate)
                generate_demo=true
                shift
                ;;
            --record)
                record_demo=true
                shift
                ;;
            --artifacts)
                artifacts_only=true
                shift
                ;;
            --help|-h)
                dev_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    # Default to generate if no options specified
    if [[ "$generate_demo" == "false" && "$record_demo" == "false" && "$artifacts_only" == "false" ]]; then
        generate_demo=true
    fi

    log_step "Managing demo content..."

    if [[ "$generate_demo" == "true" ]]; then
        _generate_demo_content
    fi

    if [[ "$record_demo" == "true" ]]; then
        _record_demo_session
    fi

    if [[ "$artifacts_only" == "true" ]]; then
        _create_demo_artifacts
    fi

    log_success "Demo management completed"
}

# Generate demo content
_generate_demo_content() {
    log_info "Generating demo content..."

    local demo_script="$SUPERNET_SCRIPTS_DIR/generate_demo_artifacts.sh"
    if [[ -f "$demo_script" ]]; then
        "$demo_script"
    else
        log_error "Demo generation script not found: $demo_script"
        return 1
    fi

    log_success "Demo content generated"
}

# Record demo session
_record_demo_session() {
    log_info "Recording demo session..."

    local record_script="$SUPERNET_SCRIPTS_DIR/record_demo.sh"
    if [[ -f "$record_script" ]]; then
        "$record_script"
    else
        log_error "Demo recording script not found: $record_script"
        return 1
    fi

    log_success "Demo session recorded"
}

# Create demo artifacts
_create_demo_artifacts() {
    log_info "Creating demo artifacts..."

    local artifacts_dir="demo-artifacts-$(date +%Y%m%d_%H%M%S)"
    ensure_dir "$artifacts_dir"

    # Copy demo files
    if [[ -d "demos" ]]; then
        cp -r demos/* "$artifacts_dir/"
    fi

    # Copy quick start guide
    if [[ -f "docs/quick-start/README.md" ]]; then
        cp "docs/quick-start/README.md" "$artifacts_dir/QUICK_START.md"
    fi

    # Copy curl examples
    if [[ -f "docs/quick-start/CURL_EXAMPLES.md" ]]; then
        cp "docs/quick-start/CURL_EXAMPLES.md" "$artifacts_dir/"
    fi

    log_success "Demo artifacts created in $artifacts_dir"
}

# =============================================================================
# DEV BUILD
# =============================================================================

dev_build() {
    local build_local=false
    local build_docker=false
    local clean_build=false

    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --local)
                build_local=true
                shift
                ;;
            --docker)
                build_docker=true
                shift
                ;;
            --clean)
                clean_build=true
                shift
                ;;
            --help|-h)
                dev_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    # Default to local build if no options specified
    if [[ "$build_local" == "false" && "$build_docker" == "false" && "$clean_build" == "false" ]]; then
        build_local=true
    fi

    log_step "Building project components..."

    if [[ "$clean_build" == "true" ]]; then
        _clean_build_artifacts
    fi

    if [[ "$build_local" == "true" ]]; then
        _build_local_components
    fi

    if [[ "$build_docker" == "true" ]]; then
        _build_docker_images
    fi

    log_success "Build completed"
}

# Clean build artifacts
_clean_build_artifacts() {
    log_info "Cleaning build artifacts..."

    # Remove common build directories
    local build_dirs=("build" "dist" "target" "node_modules" ".next")
    for dir in "${build_dirs[@]}"; do
        if [[ -d "$dir" ]]; then
            log_debug "Removing $dir"
            rm -rf "$dir"
        fi
    done

    # Clean Docker images
    if command_exists docker; then
        log_debug "Cleaning Docker build cache"
        docker builder prune -f >/dev/null 2>&1 || true
    fi

    log_success "Build artifacts cleaned"
}

# Build local components
_build_local_components() {
    log_info "Building local components..."

    # Use existing build script
    local build_script="$SUPERNET_SCRIPTS_DIR/build_local.sh"
    if [[ -f "$build_script" ]]; then
        "$build_script"
    else
        log_error "Local build script not found: $build_script"
        return 1
    fi

    log_success "Local components built"
}

# Build Docker images
_build_docker_images() {
    log_info "Building Docker images..."

    # Check prerequisites
    check_prerequisites docker
    docker_check

    # Build faucet image if Dockerfile exists
    if [[ -f "tooling/faucet/Dockerfile" ]]; then
        log_info "Building faucet Docker image..."
        docker build -t supernet/faucet:latest tooling/faucet/
    fi

    # Build other images as needed
    log_success "Docker images built"
}
