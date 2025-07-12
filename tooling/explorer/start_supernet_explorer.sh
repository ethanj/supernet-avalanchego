#!/bin/bash
# SuperNet Explorer Startup Script

set -e

echo "🚀 Starting SuperNet Explorer..."

# Run any pre-startup checks
echo "🔍 Checking database connection..."
until pg_isready -h ${DATABASE_HOST:-db} -p ${DATABASE_PORT:-5432} -U ${DATABASE_USER:-supernet}; do
  echo "⏳ Waiting for database..."
  sleep 2
done

echo "🔍 Checking Redis connection..."
until redis-cli -h ${REDIS_HOST:-redis} -p ${REDIS_PORT:-6379} ping; do
  echo "⏳ Waiting for Redis..."
  sleep 2
done

echo "✅ All dependencies ready"

# Start the application
echo "🌟 Starting Blockscout with SuperNet enhancements..."
exec /app/bin/blockscout start
