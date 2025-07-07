# SuperNet Developer Documentation

This directory contains developer-facing guides and API documentation for SuperNet tooling.

## Contents

- `api/` - REST API documentation
- `graphql/` - GraphQL schema and query examples
- `sdk/` - SDK usage examples and guides
- `integration/` - Integration guides for different platforms

## Phase-1 Documentation

During Phase-1, this directory will be populated with:

1. **Faucet API Documentation**
   - Endpoint specifications
   - Rate limiting details
   - Example requests/responses

2. **RPC Interface Documentation**
   - Standard Ethereum JSON-RPC methods
   - Custom SuperNet methods
   - KV precompile interface

3. **GraphQL API Documentation**
   - Schema definitions
   - Query examples
   - Subscription patterns

4. **Integration Examples**
   - Web3.js integration
   - Ethers.js examples
   - MetaMask configuration

## Auto-Generation

Documentation will be automatically generated from:
- OpenAPI specifications
- GraphQL schema introspection
- Code comments and annotations
- Integration test examples

## Local Development

```bash
# Generate documentation
pnpm run docs:generate

# Serve documentation locally
pnpm run docs:serve

# Validate API specifications
pnpm run docs:validate
```
