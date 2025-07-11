#!/bin/bash

# SuperNet Faucet Docker Build Script
# Builds multi-architecture Docker images for the faucet service

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
IMAGE_NAME="supernet/faucet"
VERSION=${VERSION:-"alpha"}
PLATFORMS=${PLATFORMS:-"linux/amd64,linux/arm64"}
PUSH=${PUSH:-false}
CACHE=${CACHE:-true}

echo -e "${BLUE}🐳 Building SuperNet Faucet Docker Image...${NC}"

# Check if we're in the right directory
if [ ! -f "tooling/faucet/Dockerfile" ]; then
    echo -e "${RED}❌ Error: Must be run from repository root${NC}"
    exit 1
fi

# Check if Docker buildx is available
if ! docker buildx version > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Docker buildx is required for multi-platform builds${NC}"
    echo -e "${YELLOW}Please install Docker Desktop or enable buildx${NC}"
    exit 1
fi

# Create buildx builder if it doesn't exist
BUILDER_NAME="supernet-builder"
if ! docker buildx inspect $BUILDER_NAME > /dev/null 2>&1; then
    echo -e "${YELLOW}📦 Creating buildx builder: $BUILDER_NAME${NC}"
    docker buildx create --name $BUILDER_NAME --driver docker-container --bootstrap
fi

# Use the builder
docker buildx use $BUILDER_NAME

# Build arguments
BUILD_ARGS=""
if [ "$CACHE" = "false" ]; then
    BUILD_ARGS="$BUILD_ARGS --no-cache"
fi

if [ "$PUSH" = "true" ]; then
    BUILD_ARGS="$BUILD_ARGS --push"
else
    BUILD_ARGS="$BUILD_ARGS --load"
fi

# Build the image
echo -e "${YELLOW}🔨 Building image: ${IMAGE_NAME}:${VERSION}${NC}"
echo -e "${YELLOW}   Platforms: ${PLATFORMS}${NC}"
echo -e "${YELLOW}   Push: ${PUSH}${NC}"
echo -e "${YELLOW}   Cache: ${CACHE}${NC}"

docker buildx build \
    --platform $PLATFORMS \
    --target production \
    --tag ${IMAGE_NAME}:${VERSION} \
    --tag ${IMAGE_NAME}:latest \
    --file tooling/faucet/Dockerfile \
    $BUILD_ARGS \
    .

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Docker image built successfully!${NC}"
    echo -e "${BLUE}Image: ${IMAGE_NAME}:${VERSION}${NC}"
    
    if [ "$PUSH" = "false" ]; then
        echo -e "${YELLOW}💡 To push the image, run with PUSH=true${NC}"
        echo -e "${YELLOW}   Example: PUSH=true ./scripts/build-docker.sh${NC}"
    fi
else
    echo -e "${RED}❌ Docker build failed${NC}"
    exit 1
fi

# Show image info if not pushing
if [ "$PUSH" = "false" ]; then
    echo -e "${BLUE}📊 Image information:${NC}"
    docker images ${IMAGE_NAME}:${VERSION}
    
    echo -e "${BLUE}🔍 Image layers:${NC}"
    docker history ${IMAGE_NAME}:${VERSION} --format "table {{.CreatedBy}}\t{{.Size}}"
fi

echo -e "${GREEN}🎉 Build complete!${NC}"
echo -e "${BLUE}Usage examples:${NC}"
echo -e "  # Run locally"
echo -e "  docker run -p 3000:3000 --env-file .env ${IMAGE_NAME}:${VERSION}"
echo -e ""
echo -e "  # Run with docker-compose"
echo -e "  docker-compose up faucet"
echo -e ""
echo -e "  # Push to registry"
echo -e "  PUSH=true ./scripts/build-docker.sh"
