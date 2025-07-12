#!/bin/bash

# SuperNet CLI - Infrastructure Help and Documentation
# Contains all help-related functions for infrastructure commands

# =============================================================================
# INFRASTRUCTURE HELP
# =============================================================================

infra_help() {
    print_supernet_banner

    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME infra <subcommand> [options]

${WHITE}SUBCOMMANDS${NC}
    ${CYAN}start${NC}       Start infrastructure services
    ${CYAN}stop${NC}        Stop infrastructure services
    ${CYAN}restart${NC}     Restart infrastructure services
    ${CYAN}status${NC}      Show infrastructure status
    ${CYAN}health${NC}      Check service health
    ${CYAN}blockscout${NC}  Manage Blockscout explorer
    ${CYAN}logs${NC}        Show service logs
    ${CYAN}clean${NC}       Clean infrastructure data

${WHITE}START OPTIONS${NC}
    --full          Start complete stack (default)
    --localnet      Start LocalNet only (local environment)
    --testnet       Start testnet with custom genesis
    --fuji          Start Fuji testnet
    --mainnet       Start mainnet
    --explorer      Start explorer stack
    --monitoring    Start monitoring stack
    --faucet        Start faucet service
    --apis          Start API services
    --env ENV       Specify environment (local, testnet, fuji, mainnet)

${WHITE}EXAMPLES${NC}
    $CLI_NAME infra start                    # Start full stack
    $CLI_NAME infra start --localnet         # Start LocalNet only
    $CLI_NAME infra stop                     # Stop all services
    $CLI_NAME infra status                   # Show status
    $CLI_NAME infra health                   # Check health

EOF
}

# Blockscout help
_blockscout_help() {
    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME infra blockscout <action> [options]

${WHITE}ACTIONS${NC}
    start       Start Blockscout services
    stop        Stop Blockscout services
    restart     Restart Blockscout services
    status      Show Blockscout status
    setup       Setup Blockscout with KV indexing
    clean       Clean Blockscout data
    logs        Show Blockscout logs

${WHITE}EXAMPLES${NC}
    $CLI_NAME infra blockscout start
    $CLI_NAME infra blockscout setup
    $CLI_NAME infra blockscout status
    $CLI_NAME infra blockscout logs

EOF
}

# Logs help
_infra_logs_help() {
    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME infra logs [service] [options]

${WHITE}ARGUMENTS${NC}
    service         Optional service name to show logs for

${WHITE}OPTIONS${NC}
    --help, -h      Show this help message

${WHITE}AVAILABLE SERVICES${NC}
    validator-1     Validator node 1 (bootstrap node)
    validator-2     Validator node 2
    validator-3     Validator node 3
    validator-4     Validator node 4
    validator-5     Validator node 5
    prometheus      Prometheus monitoring server

${WHITE}EXAMPLES${NC}
    $CLI_NAME infra logs                    # Show all infrastructure logs
    $CLI_NAME infra logs validator-1        # Show logs for validator 1
    $CLI_NAME infra logs prometheus         # Show Prometheus logs

${WHITE}DESCRIPTION${NC}
    Show logs from infrastructure services. If no service is specified,
    shows logs from all running services. Service names are mapped to
    the corresponding Docker Compose service names automatically.

EOF
}
