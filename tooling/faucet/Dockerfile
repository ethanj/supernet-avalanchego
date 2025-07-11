# SuperNet Faucet Dockerfile
# Multi-stage build for production-ready container

FROM node:20-alpine AS builder

# Set working directory
WORKDIR /app

# Install build dependencies
RUN apk add --no-cache \
    python3 \
    make \
    g++ \
    git \
    curl

# Copy package files
COPY tooling/package.json tooling/pnpm-lock.yaml ./
COPY tooling/faucet/package.json ./faucet/

# Install pnpm
RUN npm install -g pnpm@8.10.0

# Install dependencies
RUN pnpm install --frozen-lockfile

# Copy source code
COPY tooling/faucet ./faucet/

# Build the application
RUN cd faucet && pnpm build

# Production stage
FROM node:20-alpine AS production

# Set environment variables
ENV NODE_ENV=production
ENV PORT=3000

# Set working directory
WORKDIR /app

# Install runtime dependencies
RUN apk add --no-cache \
    dumb-init \
    curl \
    tini

# Install pnpm
RUN npm install -g pnpm@8.10.0

# Copy package files
COPY tooling/package.json tooling/pnpm-lock.yaml ./
COPY tooling/faucet/package.json ./faucet/

# Install production dependencies only
RUN pnpm install --frozen-lockfile --prod && \
    pnpm store prune && \
    rm -rf /tmp/*

# Copy built application from builder stage
COPY --from=builder /app/faucet/dist ./faucet/dist

# Create non-root user
RUN addgroup -g 1001 -S faucet && \
    adduser -S faucet -u 1001

# Change ownership to non-root user
RUN chown -R faucet:faucet /app

# Switch to non-root user
USER faucet

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:${PORT}/health || exit 1

# Expose port
EXPOSE ${PORT}

# Use tini to handle signals properly
ENTRYPOINT ["tini", "--"]

# Start the application
CMD ["node", "faucet/dist/index.js"]

# Labels for metadata
LABEL org.opencontainers.image.title="SuperNet Faucet"
LABEL org.opencontainers.image.description="Token faucet service for SuperNet LocalNet"
LABEL org.opencontainers.image.vendor="SuperNet Labs"
LABEL org.opencontainers.image.licenses="MIT"
LABEL org.opencontainers.image.source="https://github.com/ethanj/supernet-monorepo"
LABEL org.opencontainers.image.documentation="https://github.com/ethanj/supernet-monorepo/tree/main/tooling/faucet"
