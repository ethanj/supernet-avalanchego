#!/bin/bash

# SCRIPT REPLACED - USE UNIFIED CLI
# ================================
# This script has been replaced by the unified CLI.
# 
# OLD USAGE:
#   ./scripts/setup_blockscout.sh setup
#   ./scripts/setup_blockscout.sh start
#   ./scripts/setup_blockscout.sh stop
#   ./scripts/setup_blockscout.sh status
#   ./scripts/setup_blockscout.sh clean
#
# NEW USAGE:
#   ./supernet-cli infra blockscout setup
#   ./supernet-cli infra blockscout start
#   ./supernet-cli infra blockscout stop
#   ./supernet-cli infra blockscout status
#   ./supernet-cli infra blockscout clean
#
# The new CLI provides the same functionality with:
# - Native implementation with better integration
# - Consistent interface with other operations
# - Improved error handling and logging
# - Better service discovery and health checking
# - Unified infrastructure management
#
# Original script moved to: scripts/legacy/setup_blockscout.sh.REPLACED
# Replacement date: $(date -u +"%Y-%m-%dT%H:%M:%SZ")

echo "❌ This script has been replaced by the unified CLI"
echo ""
echo "Please use: ./supernet-cli infra blockscout"
echo ""
echo "For help: ./supernet-cli infra blockscout --help"
echo ""
echo "Command mapping:"
echo "  OLD: ./scripts/setup_blockscout.sh setup   → NEW: ./supernet-cli infra blockscout setup"
echo "  OLD: ./scripts/setup_blockscout.sh start   → NEW: ./supernet-cli infra blockscout start"
echo "  OLD: ./scripts/setup_blockscout.sh stop    → NEW: ./supernet-cli infra blockscout stop"
echo "  OLD: ./scripts/setup_blockscout.sh status  → NEW: ./supernet-cli infra blockscout status"
echo "  OLD: ./scripts/setup_blockscout.sh clean   → NEW: ./supernet-cli infra blockscout clean"
echo ""
exit 1
