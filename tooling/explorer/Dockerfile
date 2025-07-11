# SuperNet Block Explorer Dockerfile
# Based on Blockscout with custom configuration

FROM node:20-alpine AS builder

WORKDIR /app

# Copy package files
COPY tooling/package.json tooling/pnpm-lock.yaml ./
COPY tooling/explorer/package.json ./explorer/

# Install pnpm
RUN npm install -g pnpm@8.10.0

# Install dependencies
RUN pnpm install --frozen-lockfile

# Copy source code
COPY tooling/explorer ./explorer/

# Build the application
RUN cd explorer && pnpm build

# Production stage
FROM node:20-alpine AS production

WORKDIR /app

# Install pnpm
RUN npm install -g pnpm@8.10.0

# Copy package files
COPY tooling/package.json tooling/pnpm-lock.yaml ./
COPY tooling/explorer/package.json ./explorer/

# Install production dependencies only
RUN pnpm install --frozen-lockfile --prod

# Copy built application
COPY --from=builder /app/explorer/dist ./explorer/dist

# Create non-root user
RUN addgroup -g 1001 -S nodejs
RUN adduser -S explorer -u 1001

# Change ownership
RUN chown -R explorer:nodejs /app
USER explorer

# Expose port
EXPOSE 4000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:4000/health || exit 1

# Start the application
CMD ["node", "explorer/dist/index.js"]
