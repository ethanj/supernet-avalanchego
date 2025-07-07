FROM node:20-alpine AS builder

WORKDIR /app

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

WORKDIR /app

# Install pnpm
RUN npm install -g pnpm@8.10.0

# Copy package files
COPY tooling/package.json tooling/pnpm-lock.yaml ./
COPY tooling/faucet/package.json ./faucet/

# Install production dependencies only
RUN pnpm install --frozen-lockfile --prod

# Copy built application
COPY --from=builder /app/faucet/dist ./faucet/dist

# Create non-root user
RUN addgroup -g 1001 -S nodejs
RUN adduser -S faucet -u 1001

# Change ownership
RUN chown -R faucet:nodejs /app
USER faucet

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:3000/health || exit 1

# Start the application
CMD ["node", "faucet/dist/index.js"]
