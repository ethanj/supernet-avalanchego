# SuperNet Development Environment
# Go 1.23 + build-base for AvalancheGo and Subnet-EVM development

FROM golang:1.23-alpine AS base

# Install build dependencies
RUN apk add --no-cache \
    build-base \
    git \
    bash \
    curl \
    jq \
    make \
    gcc \
    musl-dev \
    linux-headers \
    ca-certificates \
    tzdata

# Set working directory
WORKDIR /workspace

# Copy go.mod files for dependency caching
COPY core/avalanchego/go.mod core/avalanchego/go.sum ./core/avalanchego/
COPY core/subnet-evm/go.mod core/subnet-evm/go.sum ./core/subnet-evm/

# Download dependencies
RUN cd core/avalanchego && go mod download
RUN cd core/subnet-evm && go mod download

# Development stage
FROM base AS development

# Install development tools
RUN go install github.com/golangci/golangci-lint/cmd/golangci-lint@latest
RUN go install golang.org/x/tools/cmd/goimports@latest
RUN go install github.com/go-delve/delve/cmd/dlv@latest
RUN go install github.com/ethereum/go-ethereum/cmd/abigen@latest

# Install pre-commit
RUN apk add --no-cache python3 py3-pip
RUN pip3 install pre-commit

# Copy source code
COPY . .

# Set up git safe directory
RUN git config --global --add safe.directory /workspace

# Expose ports
EXPOSE 9650 9651 8080

# Default command
CMD ["bash"]

# Production build stage
FROM base AS builder

# Copy source code
COPY . .

# Build AvalancheGo
RUN cd core/avalanchego && ./scripts/build.sh

# Build Subnet-EVM
RUN cd core/subnet-evm && ./scripts/build.sh

# Build precompiles
RUN cd core/precompiles && go build -o ../../build/ ./...

# Production stage
FROM alpine:latest AS production

# Install runtime dependencies
RUN apk add --no-cache ca-certificates tzdata

# Create non-root user
RUN addgroup -g 1001 -S supernet && \
    adduser -S supernet -u 1001 -G supernet

# Copy built binaries
COPY --from=builder /workspace/build/ /usr/local/bin/
COPY --from=builder /workspace/core/avalanchego/build/avalanchego /usr/local/bin/
COPY --from=builder /workspace/core/subnet-evm/build/ /usr/local/bin/

# Set ownership
RUN chown -R supernet:supernet /usr/local/bin/

# Switch to non-root user
USER supernet

# Expose ports
EXPOSE 9650 9651

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:9650/ext/health || exit 1

# Default command
CMD ["avalanchego"]
