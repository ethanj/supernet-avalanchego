#!/bin/bash

# SuperNet Validator Node Bootstrap Script
# Automatically configures and starts AvalancheGo validator on AWS EC2

set -e

# Configuration
ENVIRONMENT="${environment}"
VALIDATOR_INDEX="${validator_index}"
GENESIS_S3_URL="${genesis_s3_url}"
DOCKER_IMAGE="${docker_image}"
NETWORK_ID="${network_id}"

# Logging setup
LOG_FILE="/var/log/supernet-bootstrap.log"
exec > >(tee -a $LOG_FILE)
exec 2>&1

echo "=== SuperNet Validator Bootstrap Started ==="
echo "Environment: $ENVIRONMENT"
echo "Validator Index: $VALIDATOR_INDEX"
echo "Timestamp: $(date)"

# Update system
echo "Updating system packages..."
apt-get update -y
apt-get upgrade -y

# Install required packages
echo "Installing required packages..."
apt-get install -y \
    docker.io \
    docker-compose \
    awscli \
    curl \
    jq \
    htop \
    unzip \
    fail2ban \
    ufw \
    prometheus-node-exporter

# Configure firewall
echo "Configuring firewall..."
ufw --force enable
ufw allow ssh
ufw allow 9650/tcp  # AvalancheGo HTTP API
ufw allow 9651/tcp  # AvalancheGo Staking
ufw allow 9090/tcp  # Prometheus metrics
ufw allow from 10.0.0.0/16  # Internal VPC traffic

# Start and enable services
echo "Starting services..."
systemctl start docker
systemctl enable docker
systemctl start prometheus-node-exporter
systemctl enable prometheus-node-exporter

# Add ubuntu user to docker group
usermod -aG docker ubuntu

# Create directories
echo "Creating directories..."
mkdir -p /opt/supernet/{data,logs,config,genesis}
mkdir -p /opt/supernet/data/avalanchego
chown -R ubuntu:ubuntu /opt/supernet

# Mount additional EBS volume for data
echo "Mounting EBS volume..."
if [ -b /dev/nvme1n1 ]; then
    # Format if not already formatted
    if ! blkid /dev/nvme1n1; then
        mkfs.ext4 /dev/nvme1n1
    fi
    
    # Mount the volume
    mount /dev/nvme1n1 /opt/supernet/data
    
    # Add to fstab for persistent mounting
    echo "/dev/nvme1n1 /opt/supernet/data ext4 defaults,nofail 0 2" >> /etc/fstab
    
    # Set ownership
    chown -R ubuntu:ubuntu /opt/supernet/data
fi

# Download genesis file from S3
echo "Downloading genesis file..."
aws s3 cp $GENESIS_S3_URL /opt/supernet/genesis/genesis.json
chown ubuntu:ubuntu /opt/supernet/genesis/genesis.json

# Create AvalancheGo configuration
echo "Creating AvalancheGo configuration..."
cat > /opt/supernet/config/node.json << EOF
{
  "network-id": $NETWORK_ID,
  "http-host": "0.0.0.0",
  "http-port": 9650,
  "staking-port": 9651,
  "public-ip": "$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)",
  "db-dir": "/root/.avalanchego/db",
  "log-dir": "/root/.avalanchego/logs",
  "log-level": "info",
  "snow-sample-size": 2,
  "snow-quorum-size": 2,
  "staking-enabled": true,
  "api-admin-enabled": false,
  "api-info-enabled": true,
  "api-keystore-enabled": false,
  "api-metrics-enabled": true,
  "http-prometheus-enabled": true,
  "genesis": "/genesis/genesis.json"
}
EOF

# Create bootstrap script for validator
echo "Creating validator bootstrap script..."
cat > /opt/supernet/start_validator.sh << 'EOF'
#!/bin/bash

# SuperNet Validator Startup Script

set -e

VALIDATOR_INDEX="${VALIDATOR_INDEX}"
DOCKER_IMAGE="${DOCKER_IMAGE}"
NETWORK_ID="${NETWORK_ID}"

echo "Starting SuperNet Validator $VALIDATOR_INDEX..."

# Stop any existing container
docker stop supernet-validator-$VALIDATOR_INDEX 2>/dev/null || true
docker rm supernet-validator-$VALIDATOR_INDEX 2>/dev/null || true

# Get bootstrap IPs for other validators
BOOTSTRAP_IPS=""
if [ "$VALIDATOR_INDEX" != "1" ]; then
    # Get other validator IPs from AWS metadata or configuration
    # For now, use a simple approach - in production, use service discovery
    for i in $(seq 1 5); do
        if [ "$i" != "$VALIDATOR_INDEX" ]; then
            # This would be replaced with actual service discovery
            # For demo purposes, we'll use the load balancer
            if [ -z "$BOOTSTRAP_IPS" ]; then
                BOOTSTRAP_IPS="validator-$i:9651"
            else
                BOOTSTRAP_IPS="$BOOTSTRAP_IPS,validator-$i:9651"
            fi
        fi
    done
fi

# Start the validator container
docker run -d \
    --name supernet-validator-$VALIDATOR_INDEX \
    --restart unless-stopped \
    -p 9650:9650 \
    -p 9651:9651 \
    -v /opt/supernet/data/avalanchego:/root/.avalanchego \
    -v /opt/supernet/genesis:/genesis:ro \
    -v /opt/supernet/config:/config:ro \
    --log-driver json-file \
    --log-opt max-size=100m \
    --log-opt max-file=5 \
    $DOCKER_IMAGE \
    --config-file=/config/node.json \
    --bootstrap-ips="$BOOTSTRAP_IPS"

echo "Validator $VALIDATOR_INDEX started successfully"

# Wait for health check
echo "Waiting for validator to be healthy..."
for i in {1..60}; do
    if curl -f http://localhost:9650/ext/health >/dev/null 2>&1; then
        echo "Validator is healthy!"
        break
    fi
    echo "Waiting... ($i/60)"
    sleep 10
done

# Log final status
docker logs supernet-validator-$VALIDATOR_INDEX --tail 20
EOF

chmod +x /opt/supernet/start_validator.sh
chown ubuntu:ubuntu /opt/supernet/start_validator.sh

# Create systemd service for the validator
echo "Creating systemd service..."
cat > /etc/systemd/system/supernet-validator.service << EOF
[Unit]
Description=SuperNet Validator $VALIDATOR_INDEX
After=docker.service
Requires=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
User=ubuntu
Group=ubuntu
WorkingDirectory=/opt/supernet
ExecStart=/opt/supernet/start_validator.sh
ExecStop=/usr/bin/docker stop supernet-validator-$VALIDATOR_INDEX
TimeoutStartSec=300

[Install]
WantedBy=multi-user.target
EOF

# Create monitoring script
echo "Creating monitoring script..."
cat > /opt/supernet/monitor.sh << 'EOF'
#!/bin/bash

# SuperNet Validator Monitoring Script

VALIDATOR_INDEX="${VALIDATOR_INDEX}"
LOG_FILE="/var/log/supernet-monitor.log"

# Function to log with timestamp
log() {
    echo "$(date): $1" | tee -a $LOG_FILE
}

# Check validator health
check_health() {
    if curl -f http://localhost:9650/ext/health >/dev/null 2>&1; then
        log "Validator $VALIDATOR_INDEX is healthy"
        return 0
    else
        log "Validator $VALIDATOR_INDEX is unhealthy"
        return 1
    fi
}

# Check Docker container status
check_container() {
    if docker ps | grep -q "supernet-validator-$VALIDATOR_INDEX"; then
        log "Container supernet-validator-$VALIDATOR_INDEX is running"
        return 0
    else
        log "Container supernet-validator-$VALIDATOR_INDEX is not running"
        return 1
    fi
}

# Restart validator if unhealthy
restart_if_needed() {
    if ! check_container || ! check_health; then
        log "Restarting validator $VALIDATOR_INDEX..."
        systemctl restart supernet-validator
        sleep 30
        if check_health; then
            log "Validator $VALIDATOR_INDEX restarted successfully"
        else
            log "Failed to restart validator $VALIDATOR_INDEX"
        fi
    fi
}

# Main monitoring loop
case "$1" in
    "health")
        check_health
        ;;
    "container")
        check_container
        ;;
    "restart")
        restart_if_needed
        ;;
    *)
        echo "Usage: $0 {health|container|restart}"
        exit 1
        ;;
esac
EOF

chmod +x /opt/supernet/monitor.sh
chown ubuntu:ubuntu /opt/supernet/monitor.sh

# Create cron job for monitoring
echo "Setting up monitoring cron job..."
cat > /etc/cron.d/supernet-monitor << EOF
# SuperNet Validator Monitoring
*/5 * * * * ubuntu /opt/supernet/monitor.sh restart >/dev/null 2>&1
EOF

# Pull Docker image
echo "Pulling Docker image..."
docker pull $DOCKER_IMAGE

# Enable and start the validator service
echo "Starting validator service..."
systemctl daemon-reload
systemctl enable supernet-validator
systemctl start supernet-validator

# Create status script
echo "Creating status script..."
cat > /opt/supernet/status.sh << 'EOF'
#!/bin/bash

echo "=== SuperNet Validator Status ==="
echo "Validator Index: ${VALIDATOR_INDEX}"
echo "Timestamp: $(date)"
echo ""

echo "=== System Status ==="
echo "Uptime: $(uptime)"
echo "Memory: $(free -h | grep Mem)"
echo "Disk: $(df -h /opt/supernet/data | tail -1)"
echo ""

echo "=== Docker Status ==="
docker ps --filter name=supernet-validator
echo ""

echo "=== Health Check ==="
if curl -f http://localhost:9650/ext/health 2>/dev/null; then
    echo "✅ Validator is healthy"
else
    echo "❌ Validator is unhealthy"
fi
echo ""

echo "=== Recent Logs ==="
docker logs supernet-validator-${VALIDATOR_INDEX} --tail 10 2>/dev/null || echo "No logs available"
EOF

chmod +x /opt/supernet/status.sh
chown ubuntu:ubuntu /opt/supernet/status.sh

# Install CloudWatch agent for monitoring
echo "Installing CloudWatch agent..."
wget https://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb
dpkg -i amazon-cloudwatch-agent.deb

# Configure CloudWatch agent
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << EOF
{
    "metrics": {
        "namespace": "SuperNet/Validator",
        "metrics_collected": {
            "cpu": {
                "measurement": ["cpu_usage_idle", "cpu_usage_iowait", "cpu_usage_user", "cpu_usage_system"],
                "metrics_collection_interval": 60
            },
            "disk": {
                "measurement": ["used_percent"],
                "metrics_collection_interval": 60,
                "resources": ["*"]
            },
            "mem": {
                "measurement": ["mem_used_percent"],
                "metrics_collection_interval": 60
            }
        },
        "dimensions": {
            "Environment": "$ENVIRONMENT",
            "ValidatorIndex": "$VALIDATOR_INDEX"
        }
    },
    "logs": {
        "logs_collected": {
            "files": {
                "collect_list": [
                    {
                        "file_path": "/var/log/supernet-bootstrap.log",
                        "log_group_name": "/supernet/$ENVIRONMENT/bootstrap",
                        "log_stream_name": "validator-$VALIDATOR_INDEX"
                    },
                    {
                        "file_path": "/var/log/supernet-monitor.log",
                        "log_group_name": "/supernet/$ENVIRONMENT/monitor",
                        "log_stream_name": "validator-$VALIDATOR_INDEX"
                    }
                ]
            }
        }
    }
}
EOF

# Start CloudWatch agent
systemctl enable amazon-cloudwatch-agent
systemctl start amazon-cloudwatch-agent

# Final status check
echo "=== Bootstrap Complete ==="
echo "Validator Index: $VALIDATOR_INDEX"
echo "Environment: $ENVIRONMENT"
echo "Timestamp: $(date)"
echo ""

# Wait a bit and check status
sleep 30
/opt/supernet/status.sh

echo "=== SuperNet Validator Bootstrap Completed Successfully ==="
