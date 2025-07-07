# Kubernetes Manifests

This directory will contain Kubernetes deployment manifests for SuperNet components.

## Phase-1 Status

During Phase-1, this directory is optional and will be populated if Kubernetes deployment is needed.

## Planned Contents

- `namespace.yaml` - SuperNet namespace
- `avalanchego-deployment.yaml` - AvalancheGo validator deployment
- `faucet-deployment.yaml` - Faucet service deployment
- `explorer-deployment.yaml` - Block explorer deployment
- `monitoring-stack.yaml` - Prometheus and Grafana deployment
- `ingress.yaml` - Ingress configuration for external access

## Development

Use the Docker Compose setup in `/ops/compose/` for local development. Kubernetes manifests are intended for production-like environments.
