# Production Deployment Guide

This guide provides comprehensive instructions for deploying SuperNet to production environments, including cloud infrastructure setup, security configuration, and operational procedures.

## 📋 Prerequisites

### Infrastructure Requirements

- **Cloud Provider**: AWS, GCP, or Azure
- **Kubernetes**: Version 1.24+ (recommended)
- **Docker**: Version 20.10+
- **Load Balancer**: Application Load Balancer (ALB) or equivalent
- **Database**: PostgreSQL 13+ for explorer data
- **Monitoring**: Prometheus + Grafana stack

### Security Requirements

- **SSL/TLS**: Valid certificates for all endpoints
- **Network Security**: VPC with proper security groups
- **Access Control**: IAM roles and policies
- **Secrets Management**: AWS Secrets Manager or equivalent
- **Backup Strategy**: Automated backup and recovery

## 🏗️ Infrastructure Setup

### 1. Cloud Infrastructure

#### AWS Deployment

```bash
# Clone infrastructure templates
git clone https://github.com/ethanj/supernet-infrastructure.git
cd supernet-infrastructure/aws

# Configure Terraform variables
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars

# Deploy infrastructure
terraform init
terraform plan
terraform apply
```

#### Required AWS Resources

- **VPC**: Multi-AZ setup with public/private subnets
- **EKS Cluster**: Kubernetes cluster for container orchestration
- **RDS**: PostgreSQL instance for explorer database
- **ElastiCache**: Redis for caching and session management
- **S3**: Storage for backups and static assets
- **CloudWatch**: Logging and monitoring
- **Route53**: DNS management
- **Certificate Manager**: SSL/TLS certificates

### 2. Kubernetes Configuration

#### Namespace Setup

```yaml
# namespace.yaml
apiVersion: v1
kind: Namespace
metadata:
  name: supernet-production
  labels:
    environment: production
    project: supernet
```

#### ConfigMap for Environment Variables

```yaml
# configmap.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: supernet-config
  namespace: supernet-production
data:
  ENVIRONMENT: "production"
  LOG_LEVEL: "info"
  NETWORK_ID: "99999"
  RPC_URL: "https://rpc.supernet.example.com"
  EXPLORER_URL: "https://explorer.supernet.example.com"
  FAUCET_URL: "https://faucet.supernet.example.com"
```

#### Secrets Management

```yaml
# secrets.yaml
apiVersion: v1
kind: Secret
metadata:
  name: supernet-secrets
  namespace: supernet-production
type: Opaque
data:
  # Base64 encoded values
  PRIVATE_KEY: <base64-encoded-private-key>
  DATABASE_URL: <base64-encoded-database-url>
  REDIS_URL: <base64-encoded-redis-url>
```

### 3. Application Deployment

#### Avalanche Node Deployment

```yaml
# avalanche-node.yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: avalanche-node
  namespace: supernet-production
spec:
  serviceName: avalanche-node
  replicas: 5
  selector:
    matchLabels:
      app: avalanche-node
  template:
    metadata:
      labels:
        app: avalanche-node
    spec:
      containers:
      - name: avalanche
        image: avaplatform/avalanchego:v1.10.0
        ports:
        - containerPort: 9650
        - containerPort: 9651
        volumeMounts:
        - name: data
          mountPath: /data
        resources:
          requests:
            memory: "4Gi"
            cpu: "2"
          limits:
            memory: "8Gi"
            cpu: "4"
  volumeClaimTemplates:
  - metadata:
      name: data
    spec:
      accessModes: ["ReadWriteOnce"]
      resources:
        requests:
          storage: 100Gi
```

#### Smart Contract Deployment

```bash
# Deploy smart contracts to production
cd smart-contracts

# Configure production network
export NETWORK=production
export RPC_URL=https://rpc.supernet.example.com
export PRIVATE_KEY=<production-private-key>

# Deploy contracts
npm run deploy:production

# Verify deployment
npm run verify:production
```

#### Faucet Service Deployment

```yaml
# faucet.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: faucet
  namespace: supernet-production
spec:
  replicas: 3
  selector:
    matchLabels:
      app: faucet
  template:
    metadata:
      labels:
        app: faucet
    spec:
      containers:
      - name: faucet-backend
        image: supernet/faucet:latest
        ports:
        - containerPort: 3000
        env:
        - name: NODE_ENV
          value: "production"
        - name: RPC_URL
          valueFrom:
            configMapKeyRef:
              name: supernet-config
              key: RPC_URL
        resources:
          requests:
            memory: "512Mi"
            cpu: "500m"
          limits:
            memory: "1Gi"
            cpu: "1"
      - name: faucet-frontend
        image: supernet/faucet-ui:latest
        ports:
        - containerPort: 3001
        resources:
          requests:
            memory: "256Mi"
            cpu: "250m"
          limits:
            memory: "512Mi"
            cpu: "500m"
```

#### Explorer Deployment

```yaml
# explorer.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: explorer
  namespace: supernet-production
spec:
  replicas: 2
  selector:
    matchLabels:
      app: explorer
  template:
    metadata:
      labels:
        app: explorer
    spec:
      containers:
      - name: explorer
        image: blockscout/blockscout:latest
        ports:
        - containerPort: 4000
        env:
        - name: DATABASE_URL
          valueFrom:
            secretKeyRef:
              name: supernet-secrets
              key: DATABASE_URL
        - name: ETHEREUM_JSONRPC_HTTP_URL
          valueFrom:
            configMapKeyRef:
              name: supernet-config
              key: RPC_URL
        resources:
          requests:
            memory: "1Gi"
            cpu: "1"
          limits:
            memory: "2Gi"
            cpu: "2"
```

## 🔒 Security Configuration

### 1. Network Security

#### Security Groups (AWS)

```bash
# Allow HTTPS traffic
aws ec2 authorize-security-group-ingress \
  --group-id sg-xxxxxxxxx \
  --protocol tcp \
  --port 443 \
  --cidr 0.0.0.0/0

# Allow RPC traffic from specific IPs
aws ec2 authorize-security-group-ingress \
  --group-id sg-xxxxxxxxx \
  --protocol tcp \
  --port 9650 \
  --cidr 10.0.0.0/8
```

#### Network Policies (Kubernetes)

```yaml
# network-policy.yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: supernet-network-policy
  namespace: supernet-production
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: ingress-nginx
    ports:
    - protocol: TCP
      port: 3000
    - protocol: TCP
      port: 3001
    - protocol: TCP
      port: 4000
```

### 2. SSL/TLS Configuration

#### Certificate Management

```yaml
# certificate.yaml
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: supernet-tls
  namespace: supernet-production
spec:
  secretName: supernet-tls-secret
  issuerRef:
    name: letsencrypt-prod
    kind: ClusterIssuer
  dnsNames:
  - supernet.example.com
  - rpc.supernet.example.com
  - explorer.supernet.example.com
  - faucet.supernet.example.com
```

### 3. Access Control

#### RBAC Configuration

```yaml
# rbac.yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  namespace: supernet-production
  name: supernet-operator
rules:
- apiGroups: [""]
  resources: ["pods", "services", "configmaps"]
  verbs: ["get", "list", "watch", "create", "update", "patch"]
- apiGroups: ["apps"]
  resources: ["deployments", "statefulsets"]
  verbs: ["get", "list", "watch", "create", "update", "patch"]
```

## 📊 Monitoring and Alerting

### 1. Prometheus Configuration

```yaml
# prometheus-config.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-config
  namespace: supernet-production
data:
  prometheus.yml: |
    global:
      scrape_interval: 15s
    scrape_configs:
    - job_name: 'avalanche-node'
      static_configs:
      - targets: ['avalanche-node:9650']
    - job_name: 'faucet'
      static_configs:
      - targets: ['faucet:3000']
    - job_name: 'explorer'
      static_configs:
      - targets: ['explorer:4000']
```

### 2. Grafana Dashboards

```bash
# Import SuperNet dashboards
curl -X POST \
  http://grafana.example.com/api/dashboards/db \
  -H 'Content-Type: application/json' \
  -d @dashboards/supernet-overview.json
```

### 3. Alerting Rules

```yaml
# alerts.yaml
groups:
- name: supernet.rules
  rules:
  - alert: AvalancheNodeDown
    expr: up{job="avalanche-node"} == 0
    for: 5m
    labels:
      severity: critical
    annotations:
      summary: "Avalanche node is down"
      description: "Avalanche node has been down for more than 5 minutes"
  
  - alert: HighTransactionLatency
    expr: avalanche_transaction_latency > 5
    for: 2m
    labels:
      severity: warning
    annotations:
      summary: "High transaction latency detected"
      description: "Transaction latency is above 5 seconds"
```

## 🔄 Backup and Recovery

### 1. Database Backup

```bash
# Automated PostgreSQL backup
#!/bin/bash
BACKUP_DIR="/backups/postgresql"
DATE=$(date +%Y%m%d_%H%M%S)

pg_dump -h $DB_HOST -U $DB_USER -d $DB_NAME > $BACKUP_DIR/explorer_$DATE.sql

# Upload to S3
aws s3 cp $BACKUP_DIR/explorer_$DATE.sql s3://supernet-backups/postgresql/
```

### 2. Blockchain Data Backup

```bash
# Backup Avalanche node data
#!/bin/bash
BACKUP_DIR="/backups/avalanche"
DATE=$(date +%Y%m%d_%H%M%S)

tar -czf $BACKUP_DIR/avalanche_data_$DATE.tar.gz /data/avalanche

# Upload to S3
aws s3 cp $BACKUP_DIR/avalanche_data_$DATE.tar.gz s3://supernet-backups/avalanche/
```

### 3. Disaster Recovery

```bash
# Disaster recovery script
#!/bin/bash

# Restore database
aws s3 cp s3://supernet-backups/postgresql/latest.sql /tmp/
psql -h $DB_HOST -U $DB_USER -d $DB_NAME < /tmp/latest.sql

# Restore Avalanche data
aws s3 cp s3://supernet-backups/avalanche/latest.tar.gz /tmp/
tar -xzf /tmp/latest.tar.gz -C /data/

# Restart services
kubectl rollout restart deployment/faucet -n supernet-production
kubectl rollout restart deployment/explorer -n supernet-production
```
