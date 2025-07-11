#!/bin/bash

# SuperNet Hasura GraphQL Gateway Setup
# Configures Hasura to provide REST and GraphQL APIs for Blockscout data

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
HASURA_ENDPOINT="http://localhost:8080"
BLOCKSCOUT_DB_URL="postgresql://blockscout:blockscout_password@localhost:5432/blockscout"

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
  
  🚀 Hasura GraphQL Gateway Setup
  📊 REST + GraphQL APIs for Blockscout
EOF
    echo -e "${NC}"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check required tools
    local required_tools=("docker" "curl" "jq")
    for tool in "${required_tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            log_error "$tool is required but not installed"
            exit 1
        fi
    done
    
    # Check if Blockscout database is running
    if ! docker ps | grep -q "supernet-blockscout-db"; then
        log_error "Blockscout database is not running. Please start it first:"
        echo "  docker-compose -f compose/blockscout.yaml up -d blockscout-db"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Start Hasura services
start_hasura() {
    log_info "Starting Hasura GraphQL Engine..."
    
    cd "$PROJECT_ROOT"
    
    # Start Hasura
    docker-compose -f compose/hasura.yaml up -d hasura
    
    # Wait for Hasura to be ready
    log_info "Waiting for Hasura to be ready..."
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f "$HASURA_ENDPOINT/healthz" &> /dev/null; then
            log_success "Hasura is ready!"
            break
        fi
        
        if [ $attempt -eq $max_attempts ]; then
            log_error "Hasura failed to start after $max_attempts attempts"
            exit 1
        fi
        
        echo "Attempt $attempt/$max_attempts - waiting..."
        sleep 5
        ((attempt++))
    done
}

# Apply Hasura metadata
apply_metadata() {
    log_info "Applying Hasura metadata..."
    
    # Check if hasura CLI is available in container
    if docker ps | grep -q "supernet-hasura"; then
        # Apply metadata using the running container
        docker exec supernet-hasura hasura-cli metadata apply \
            --endpoint "$HASURA_ENDPOINT" \
            --project-dir /hasura-metadata
        
        log_success "Hasura metadata applied successfully"
    else
        log_warning "Hasura container not found, metadata will be applied on next startup"
    fi
}

# Create custom database functions for KV operations
create_kv_functions() {
    log_info "Creating custom database functions for KV operations..."
    
    # Connect to database and create functions
    docker exec supernet-blockscout-db psql -U blockscout -d blockscout << 'EOF'
-- Function to get KV operations with decoded data
CREATE OR REPLACE FUNCTION kv_operations(
    limit_count INTEGER DEFAULT 10,
    offset_count INTEGER DEFAULT 0
)
RETURNS TABLE (
    tx_hash BYTEA,
    block_number BIGINT,
    operation_type TEXT,
    key_hash BYTEA,
    value_hash BYTEA,
    caller_address BYTEA,
    timestamp TIMESTAMP
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        l.transaction_hash,
        l.block_number,
        CASE 
            WHEN l.first_topic = '\x4d7b8c1b9b8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c'::bytea THEN 'SET'
            WHEN l.first_topic = '\x8c5be1e5ebec7d5bd14f71427d1e84f3dd0314c0f7b2291e5b200ac8c7c3b925'::bytea THEN 'DELETE'
            ELSE 'UNKNOWN'
        END,
        l.second_topic,
        l.third_topic,
        l.fourth_topic,
        b.timestamp
    FROM logs l
    JOIN blocks b ON l.block_number = b.number
    WHERE l.address_hash = '\x0300000000000000000000000000000000000001'::bytea
    ORDER BY l.block_number DESC
    LIMIT limit_count OFFSET offset_count;
END;
$$ LANGUAGE plpgsql;

-- Function to get KV operation statistics
CREATE OR REPLACE FUNCTION kv_stats()
RETURNS TABLE (
    total_operations BIGINT,
    set_operations BIGINT,
    delete_operations BIGINT,
    unique_keys BIGINT,
    last_operation_time TIMESTAMP
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(*) as total_ops,
        COUNT(*) FILTER (WHERE first_topic = '\x4d7b8c1b9b8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c'::bytea) as set_ops,
        COUNT(*) FILTER (WHERE first_topic = '\x8c5be1e5ebec7d5bd14f71427d1e84f3dd0314c0f7b2291e5b200ac8c7c3b925'::bytea) as delete_ops,
        COUNT(DISTINCT second_topic) as unique_keys,
        MAX(b.timestamp) as last_op_time
    FROM logs l
    JOIN blocks b ON l.block_number = b.number
    WHERE l.address_hash = '\x0300000000000000000000000000000000000001'::bytea;
END;
$$ LANGUAGE plpgsql;

-- Grant permissions
GRANT EXECUTE ON FUNCTION kv_operations TO blockscout;
GRANT EXECUTE ON FUNCTION kv_stats TO blockscout;
EOF
    
    log_success "Custom KV functions created"
}

# Test GraphQL and REST endpoints
test_endpoints() {
    log_info "Testing GraphQL and REST endpoints..."
    
    # Test GraphQL endpoint
    local graphql_response=$(curl -s -X POST "$HASURA_ENDPOINT/v1/graphql" \
        -H "Content-Type: application/json" \
        -d '{"query": "{ __schema { queryType { name } } }"}')
    
    if echo "$graphql_response" | jq -e '.data.schema.queryType.name' &> /dev/null; then
        log_success "GraphQL endpoint is working"
    else
        log_error "GraphQL endpoint test failed"
        echo "Response: $graphql_response"
    fi
    
    # Test REST endpoint
    local rest_response=$(curl -s "$HASURA_ENDPOINT/api/rest/blocks?limit=1")
    
    if echo "$rest_response" | jq -e '.blocks' &> /dev/null; then
        log_success "REST endpoint is working"
    else
        log_warning "REST endpoint test failed (may be due to no data)"
        echo "Response: $rest_response"
    fi
}

# Display access information
display_info() {
    log_info "Hasura GraphQL Gateway is ready!"
    echo ""
    echo "🔗 Access URLs:"
    echo "  • GraphQL Endpoint: $HASURA_ENDPOINT/v1/graphql"
    echo "  • REST API Base: $HASURA_ENDPOINT/api/rest/"
    echo "  • Hasura Console: $HASURA_ENDPOINT/console"
    echo "  • Health Check: $HASURA_ENDPOINT/healthz"
    echo ""
    echo "📊 Available REST Endpoints:"
    echo "  • GET /api/rest/blocks - List recent blocks"
    echo "  • GET /api/rest/blocks/:blockNumber - Get specific block"
    echo "  • GET /api/rest/transactions - List recent transactions"
    echo "  • GET /api/rest/transactions/:txHash - Get specific transaction"
    echo "  • GET /api/rest/addresses/:address - Get address info"
    echo "  • GET /api/rest/kv/operations - List KV precompile operations"
    echo "  • GET /api/rest/kv/stats - Get KV operation statistics"
    echo ""
    echo "🔍 Example Queries:"
    echo "  curl $HASURA_ENDPOINT/api/rest/blocks?limit=5"
    echo "  curl $HASURA_ENDPOINT/api/rest/kv/operations?limit=10"
    echo "  curl $HASURA_ENDPOINT/api/rest/kv/stats"
    echo ""
    echo "📖 GraphQL Playground: $HASURA_ENDPOINT/console"
}

# Main execution
main() {
    print_banner
    
    case "${1:-}" in
        start)
            check_prerequisites
            start_hasura
            create_kv_functions
            apply_metadata
            test_endpoints
            display_info
            ;;
        stop)
            log_info "Stopping Hasura services..."
            cd "$PROJECT_ROOT"
            docker-compose -f compose/hasura.yaml down
            log_success "Hasura services stopped"
            ;;
        restart)
            log_info "Restarting Hasura services..."
            cd "$PROJECT_ROOT"
            docker-compose -f compose/hasura.yaml down
            sleep 2
            main start
            ;;
        test)
            test_endpoints
            ;;
        *)
            echo "SuperNet Hasura GraphQL Gateway Setup"
            echo ""
            echo "Usage: $0 <command>"
            echo ""
            echo "Commands:"
            echo "  start     Start Hasura and configure GraphQL/REST APIs"
            echo "  stop      Stop Hasura services"
            echo "  restart   Restart Hasura services"
            echo "  test      Test GraphQL and REST endpoints"
            echo ""
            echo "Examples:"
            echo "  $0 start                    # Start and configure Hasura"
            echo "  $0 test                     # Test endpoints"
            echo "  $0 stop                     # Stop services"
            ;;
    esac
}

# Run main function
main "$@"
