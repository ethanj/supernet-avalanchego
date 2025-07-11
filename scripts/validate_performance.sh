#!/bin/bash

# SCRIPT REPLACED - USE UNIFIED CLI
# ================================
# This script has been replaced by the unified CLI.
# 
# OLD USAGE:
#   ./scripts/validate_performance.sh
#   ./scripts/validate_performance.sh full
#   ./scripts/validate_performance.sh quick
#
# NEW USAGE:
#   ./supernet-cli test performance
#   ./supernet-cli test performance --duration 300 --tps 250
#   ./supernet-cli test performance --duration 60 --tps 100 --report
#
# The new CLI provides the same functionality with:
# - Native implementation (not wrapper)
# - Better error handling and logging
# - Consistent interface with other operations
# - Improved validation and feedback
# - Real-time progress reporting
# - Comprehensive result analysis
#
# Original script moved to: scripts/legacy/validate_performance.sh.REPLACED
# Replacement date: $(date -u +"%Y-%m-%dT%H:%M:%SZ")

echo "❌ This script has been replaced by the unified CLI"
echo ""
echo "Please use: ./supernet-cli test performance"
echo ""
echo "For help: ./supernet-cli test --help"
echo ""
echo "Examples:"
echo "  ./supernet-cli test performance --duration 300 --tps 250"
echo "  ./supernet-cli test performance --duration 60 --tps 100 --report"
echo ""
exit 1
