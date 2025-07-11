#!/bin/bash

# SuperNet CLI - Release Commands
# Release management functionality

# =============================================================================
# RELEASE HELP
# =============================================================================

release_help() {
    print_supernet_banner
    
    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME release <subcommand> [options]

${WHITE}SUBCOMMANDS${NC}
    ${CYAN}prepare${NC}     Prepare release artifacts
    ${CYAN}create${NC}      Create release tag and GitHub release
    ${CYAN}deploy${NC}      Deploy release to environment

${WHITE}PREPARE OPTIONS${NC}
    --version <version>    Release version (default: auto-detect)
    --artifacts           Generate release artifacts
    --checksums           Generate checksums

${WHITE}CREATE OPTIONS${NC}
    --tag <tag>           Release tag (default: v1.0.0-phase1)
    --gpg-key <key>       GPG key for signing
    --draft               Create as draft release

${WHITE}DEPLOY OPTIONS${NC}
    --environment <env>   Target environment (fiji, mainnet)
    --strategy <strategy> Deployment strategy (blue-green, rolling)

${WHITE}EXAMPLES${NC}
    $CLI_NAME release prepare                     # Prepare release
    $CLI_NAME release create --tag v1.0.1        # Create release
    $CLI_NAME release deploy --environment fiji  # Deploy to Fiji

EOF
}

# =============================================================================
# RELEASE PREPARE
# =============================================================================

release_prepare() {
    local version=""
    local generate_artifacts=true
    local generate_checksums=true
    
    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --version)
                version="$2"
                shift 2
                ;;
            --artifacts)
                generate_artifacts=true
                shift
                ;;
            --checksums)
                generate_checksums=true
                shift
                ;;
            --help|-h)
                release_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done
    
    log_step "Preparing release..."
    
    # Auto-detect version if not provided
    if [[ -z "$version" ]]; then
        version="$SUPERNET_VERSION"
        log_info "Using auto-detected version: $version"
    fi
    
    # Check prerequisites
    check_prerequisites git docker
    
    # Validate repository state
    _validate_repository_state
    
    # Run tests before release
    log_info "Running pre-release tests..."
    test_smoke
    
    # Generate artifacts if requested
    if [[ "$generate_artifacts" == "true" ]]; then
        _generate_release_artifacts "$version"
    fi
    
    # Generate checksums if requested
    if [[ "$generate_checksums" == "true" ]]; then
        _generate_checksums
    fi
    
    log_success "Release preparation completed"
}

# Validate repository state
_validate_repository_state() {
    log_info "Validating repository state..."
    
    # Check for uncommitted changes
    if ! git diff --quiet || ! git diff --cached --quiet; then
        log_error "Repository has uncommitted changes"
        git status --porcelain
        return 1
    fi
    
    # Check current branch
    local current_branch
    current_branch=$(git rev-parse --abbrev-ref HEAD)
    if [[ "$current_branch" != "main" ]]; then
        log_warn "Not on main branch (current: $current_branch)"
    fi
    
    log_success "Repository state validation passed"
}

# Generate release artifacts
_generate_release_artifacts() {
    local version="$1"
    
    log_info "Generating release artifacts for version $version..."
    
    local artifacts_dir="release-artifacts-$version"
    ensure_dir "$artifacts_dir"
    
    # Copy key files
    if [[ -f "genesis/genesis.json" ]]; then
        cp "genesis/genesis.json" "$artifacts_dir/"
    fi
    
    cp "docker-compose.tooling.yaml" "$artifacts_dir/"
    cp ".env.sample" "$artifacts_dir/"
    
    # Copy documentation
    ensure_dir "$artifacts_dir/docs"
    cp -r docs/quick-start "$artifacts_dir/docs/"
    cp -r docs/abi "$artifacts_dir/docs/"
    
    # Copy scripts
    ensure_dir "$artifacts_dir/scripts"
    cp scripts/start_demo.sh "$artifacts_dir/scripts/"
    cp scripts/health_check.sh "$artifacts_dir/scripts/"
    chmod +x "$artifacts_dir/scripts/"*.sh
    
    log_success "Release artifacts generated in $artifacts_dir"
}

# Generate checksums
_generate_checksums() {
    log_info "Generating checksums..."
    
    find . -name "release-artifacts-*" -type d | while read -r artifacts_dir; do
        if [[ -d "$artifacts_dir" ]]; then
            cd "$artifacts_dir"
            find . -type f -exec sha256sum {} \; > SHA256SUMS
            cd ..
            log_debug "Checksums generated for $artifacts_dir"
        fi
    done
    
    log_success "Checksums generated"
}

# =============================================================================
# RELEASE CREATE
# =============================================================================

release_create() {
    local tag="v1.0.0-phase1"
    local gpg_key=""
    local draft=false
    
    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --tag)
                tag="$2"
                shift 2
                ;;
            --gpg-key)
                gpg_key="$2"
                shift 2
                ;;
            --draft)
                draft=true
                shift
                ;;
            --help|-h)
                release_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done
    
    log_step "Creating release $tag..."
    
    # Check prerequisites
    check_prerequisites git gh
    
    # Use the existing release creation script
    local release_script="$SUPERNET_SCRIPTS_DIR/create_final_release.sh"
    if [[ -f "$release_script" ]]; then
        log_info "Executing release creation script..."
        
        # Set environment variables
        export RELEASE_TAG="$tag"
        if [[ -n "$gpg_key" ]]; then
            export GPG_KEY_ID="$gpg_key"
        fi
        
        "$release_script" create
    else
        log_error "Release script not found: $release_script"
        return 1
    fi
    
    log_success "Release $tag created successfully"
}

# =============================================================================
# RELEASE DEPLOY
# =============================================================================

release_deploy() {
    local environment=""
    local strategy="blue-green"
    
    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --environment)
                environment="$2"
                shift 2
                ;;
            --strategy)
                strategy="$2"
                shift 2
                ;;
            --help|-h)
                release_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done
    
    if [[ -z "$environment" ]]; then
        log_error "Environment is required for deployment"
        log_info "Available environments: fiji, mainnet"
        return 1
    fi
    
    log_step "Deploying to $environment using $strategy strategy..."
    
    # Check prerequisites
    check_prerequisites aws terraform docker
    
    case "$environment" in
        fiji)
            _deploy_to_fiji "$strategy"
            ;;
        mainnet)
            _deploy_to_mainnet "$strategy"
            ;;
        *)
            log_error "Unknown environment: $environment"
            log_info "Available environments: fiji, mainnet"
            return 1
            ;;
    esac
    
    log_success "Deployment to $environment completed"
}

# Deploy to Fiji testnet
_deploy_to_fiji() {
    local strategy="$1"
    
    log_info "Deploying to Fiji testnet..."
    
    local deploy_script="$SUPERNET_SCRIPTS_DIR/deploy_fiji.sh"
    if [[ -f "$deploy_script" ]]; then
        export DEPLOYMENT_STRATEGY="$strategy"
        "$deploy_script" deploy
    else
        log_error "Fiji deployment script not found: $deploy_script"
        return 1
    fi
}

# Deploy to mainnet
_deploy_to_mainnet() {
    local strategy="$1"
    
    log_warn "Mainnet deployment not yet implemented"
    log_info "This would deploy to production mainnet using $strategy strategy"
    
    # Placeholder for mainnet deployment
    return 1
}
