#!/bin/bash

# Comprehensive Debug Logging Setup Script
# This script enables maximum logging for Avalanche network debugging

set -e

echo "=== Comprehensive Avalanche Debug Logging Setup ==="
echo "Timestamp: $(date)"
echo "Working Directory: $(pwd)"

# Create debug log directories
DEBUG_LOG_DIR="/tmp/avalanche-debug-logs-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$DEBUG_LOG_DIR"
echo "Created debug log directory: $DEBUG_LOG_DIR"

# Stop any existing network
echo "Stopping existing network..."
avalanche network stop || echo "No network was running"

# Clean previous state if needed
echo "Cleaning previous network state..."
avalanche network clean --force || echo "No previous state to clean"

# Create comprehensive AvalancheGo config
AVALANCHEGO_CONFIG="$DEBUG_LOG_DIR/avalanchego-config.json"
cat > "$AVALANCHEGO_CONFIG" << EOF
{
  "log-level": "DEBUG",
  "log-display-level": "DEBUG",
  "log-format": "json",
  "log-dir": "$DEBUG_LOG_DIR",
  "log-file": "avalanchego-main.log",
  "log-rotater-max-size": 500,
  "log-rotater-max-files": 20,
  "log-rotater-max-age": 7,
  "log-rotater-compress-enabled": false,
  "network-id": "local",
  "http-host": "0.0.0.0",
  "http-port": 9650,
  "staking-port": 9651,
  "public-ip": "127.0.0.1",
  "db-dir": "$DEBUG_LOG_DIR/db",
  "plugin-dir": "./plugins",
  "bootstrap-beacon-connection-timeout": "1m",
  "bootstrap-ids": "",
  "bootstrap-ips": "",
  "api-admin-enabled": true,
  "api-info-enabled": true,
  "api-keystore-enabled": true,
  "api-metrics-enabled": true,
  "api-health-enabled": true,
  "index-enabled": true,
  "api-ipcs-enabled": true,
  "chain-config-dir": "$DEBUG_LOG_DIR/chain-configs",
  "subnet-config-dir": "$DEBUG_LOG_DIR/subnet-configs",
  "vm-aliases-file": "$DEBUG_LOG_DIR/vm-aliases.json"
}
EOF

echo "Created AvalancheGo config: $AVALANCHEGO_CONFIG"

# Create VM aliases for custom VM
VM_ALIASES_FILE="$DEBUG_LOG_DIR/vm-aliases.json"
cat > "$VM_ALIASES_FILE" << EOF
{
  "koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei": ["custom_vm", "customvm"]
}
EOF

# Create chain config directory structure
mkdir -p "$DEBUG_LOG_DIR/chain-configs"
mkdir -p "$DEBUG_LOG_DIR/subnet-configs"

# Create comprehensive chain config for our custom blockchain
CHAIN_CONFIG_DIR="$DEBUG_LOG_DIR/chain-configs/2r2SR6bCPt5XM38v1HcFrNBs1G2JPsghYL271hcw5SFKhZiqVN"
mkdir -p "$CHAIN_CONFIG_DIR"

cat > "$CHAIN_CONFIG_DIR/config.json" << EOF
{
  "log-level": "DEBUG",
  "log-display-level": "DEBUG",
  "log-format": "json",
  "rpc-gas-cap": 50000000,
  "rpc-tx-fee-cap": 100,
  "api-max-duration": "30s",
  "ws-cpu-refill-rate": "0.5s",
  "ws-cpu-max-stored": "30s",
  "api-max-concurrent-requests": 256,
  "rpc-chunk-size": 1024,
  "db-enabled": true,
  "db-path": "$DEBUG_LOG_DIR/chaindb",
  "snapshots-enabled": true,
  "accept-unconnected-peers": true,
  "bootstrap-timeout": "30s",
  "consensus-app-concurrency": 4,
  "proposer-min-block-delay": "1s",
  "proposer-num-histories-to-keep": 5
}
EOF

# Create subnet config for comprehensive logging
SUBNET_CONFIG_FILE="$DEBUG_LOG_DIR/subnet-configs/ZTf9GMpqJXpZmDGGYX8wbZV3cGAqs4uXufVwtBdmJf5ru8B2X.json"
cat > "$SUBNET_CONFIG_FILE" << EOF
{
  "log-level": "DEBUG",
  "log-display-level": "DEBUG",
  "validatorOnly": false,
  "consensusParameters": {
    "k": 14,
    "alpha": 15,
    "betaVirtuous": 20,
    "betaRogue": 30,
    "concurrentRepolls": 4,
    "optimalProcessing": 10,
    "maxOutstandingItems": 256,
    "maxItemProcessingTime": "30s"
  }
}
EOF

echo "Created comprehensive configuration files"

# Create monitoring script
MONITOR_SCRIPT="$DEBUG_LOG_DIR/monitor-logs.sh"
cat > "$MONITOR_SCRIPT" << 'EOF'
#!/bin/bash
echo "=== Real-time Log Monitor ==="
echo "Monitoring all debug logs for key events..."
echo "Press Ctrl+C to stop"

# Function to colorize output
colorize() {
    while read line; do
        if echo "$line" | grep -q "ERROR"; then
            echo -e "\033[31m$line\033[0m"  # Red
        elif echo "$line" | grep -q "WARN"; then
            echo -e "\033[33m$line\033[0m"  # Yellow
        elif echo "$line" | grep -q "bootstrap"; then
            echo -e "\033[32m$line\033[0m"  # Green
        elif echo "$line" | grep -q "validator"; then
            echo -e "\033[34m$line\033[0m"  # Blue
        elif echo "$line" | grep -q "RPC\|rpc"; then
            echo -e "\033[35m$line\033[0m"  # Magenta
        elif echo "$line" | grep -q "consensus"; then
            echo -e "\033[36m$line\033[0m"  # Cyan
        else
            echo "$line"
        fi
    done
}

# Monitor all log files
tail -f "$DEBUG_LOG_DIR"/*.log 2>/dev/null | grep -E "(ERROR|WARN|bootstrap|validator|RPC|rpc|consensus|subnet|blockchain|VM|genesis|peer|network)" | colorize
EOF

chmod +x "$MONITOR_SCRIPT"
echo "Created log monitoring script: $MONITOR_SCRIPT"

# Create log analysis script
ANALYSIS_SCRIPT="$DEBUG_LOG_DIR/analyze-logs.sh"
cat > "$ANALYSIS_SCRIPT" << 'EOF'
#!/bin/bash
echo "=== Log Analysis Report ==="
echo "Generated: $(date)"
echo

LOG_DIR="$1"
if [ -z "$LOG_DIR" ]; then
    LOG_DIR="."
fi

echo "Analyzing logs in: $LOG_DIR"
echo "=================================="

echo "1. ERROR Messages:"
grep -r "ERROR" "$LOG_DIR"/*.log 2>/dev/null | head -20
echo

echo "2. WARNING Messages:"
grep -r "WARN" "$LOG_DIR"/*.log 2>/dev/null | head -20
echo

echo "3. Bootstrap Events:"
grep -r "bootstrap" "$LOG_DIR"/*.log 2>/dev/null | head -20
echo

echo "4. Validator Events:"
grep -r "validator" "$LOG_DIR"/*.log 2>/dev/null | head -20
echo

echo "5. RPC Events:"
grep -r -i "rpc" "$LOG_DIR"/*.log 2>/dev/null | head -20
echo

echo "6. Consensus Events:"
grep -r "consensus" "$LOG_DIR"/*.log 2>/dev/null | head -20
echo

echo "7. Network Events:"
grep -r "network\|peer" "$LOG_DIR"/*.log 2>/dev/null | head -20
echo

echo "8. VM Events:"
grep -r "VM\|virtual machine" "$LOG_DIR"/*.log 2>/dev/null | head -20
echo

echo "Analysis complete."
EOF

chmod +x "$ANALYSIS_SCRIPT"
echo "Created log analysis script: $ANALYSIS_SCRIPT"

# Create state capture script
STATE_SCRIPT="$DEBUG_LOG_DIR/capture-state.sh"
cat > "$STATE_SCRIPT" << 'EOF'
#!/bin/bash
echo "=== System State Capture ==="
echo "Timestamp: $(date)"

STATE_FILE="system-state-$(date +%Y%m%d-%H%M%S).log"

{
    echo "=== Process Information ==="
    ps aux | grep avalanche
    echo
    
    echo "=== Network Connections ==="
    netstat -tulpn | grep -E "(9650|9651|9652)"
    echo
    
    echo "=== API Health Checks ==="
    curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"health.health","params":{},"id":1}' http://127.0.0.1:9650/ext/health || echo "Health API failed"
    echo
    
    echo "=== Info API ==="
    curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"info.getNodeID","params":{},"id":1}' http://127.0.0.1:9650/ext/info || echo "Info API failed"
    echo
    
    echo "=== P-Chain Status ==="
    curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"info.isBootstrapped","params":{"chain":"P"},"id":1}' http://127.0.0.1:9650/ext/info || echo "P-Chain status failed"
    echo
    
    echo "=== Platform Validators ==="
    curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"platform.getCurrentValidators","params":{},"id":1}' http://127.0.0.1:9650/ext/P || echo "Platform validators failed"
    echo
    
    echo "=== Subnet Validators ==="
    curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"platform.getCurrentValidators","params":{"subnetID":"ZTf9GMpqJXpZmDGGYX8wbZV3cGAqs4uXufVwtBdmJf5ru8B2X"},"id":1}' http://127.0.0.1:9650/ext/P || echo "Subnet validators failed"
    echo
    
    echo "=== Blockchains ==="
    curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"platform.getBlockchains","params":{},"id":1}' http://127.0.0.1:9650/ext/P || echo "Blockchains failed"
    echo
    
    echo "=== File System State ==="
    find ~/.avalanche-cli -name "*.log" -exec ls -la {} \; 2>/dev/null | head -20
    echo
    
} > "$STATE_FILE"

echo "State captured to: $STATE_FILE"
EOF

chmod +x "$STATE_SCRIPT"
echo "Created state capture script: $STATE_SCRIPT"

echo
echo "=== Setup Complete ==="
echo "Debug log directory: $DEBUG_LOG_DIR"
echo "Configuration files created:"
echo "  - AvalancheGo config: $AVALANCHEGO_CONFIG"
echo "  - VM aliases: $VM_ALIASES_FILE"
echo "  - Chain config: $CHAIN_CONFIG_DIR/config.json"
echo "  - Subnet config: $SUBNET_CONFIG_FILE"
echo
echo "Utility scripts created:"
echo "  - Monitor logs: $MONITOR_SCRIPT"
echo "  - Analyze logs: $ANALYSIS_SCRIPT"
echo "  - Capture state: $STATE_SCRIPT"
echo
echo "Next steps:"
echo "1. Start network with: avalanche network start --avalanchego-version v1.13.2"
echo "2. Monitor logs with: $MONITOR_SCRIPT"
echo "3. Capture state with: $STATE_SCRIPT"
echo "4. Analyze logs with: $ANALYSIS_SCRIPT $DEBUG_LOG_DIR"
