#!/bin/bash

# SCRIPT REPLACED - USE UNIFIED CLI
# ================================
# This script has been replaced by the unified CLI.
# 
# OLD USAGE:
#   ./scripts/setup_env.sh
#   ./scripts/setup_env.sh --production
#   ./scripts/setup_env.sh --staging
#
# NEW USAGE:
#   ./supernet-cli dev setup
#   ./supernet-cli dev setup --production
#   ./supernet-cli dev setup --staging
#
# The new CLI provides the same functionality with:
# - Better error handling and logging
# - Consistent interface with other operations
# - Improved validation and feedback
# - Native implementation (not a wrapper)
#
# Original script moved to: scripts/legacy/setup_env.sh.REPLACED
# Replacement date: $(date -u +"%Y-%m-%dT%H:%M:%SZ")

echo "❌ This script has been replaced by the unified CLI"
echo ""
echo "Please use: ./supernet-cli dev setup"
echo ""
echo "For help: ./supernet-cli dev --help"
echo ""
exit 1
