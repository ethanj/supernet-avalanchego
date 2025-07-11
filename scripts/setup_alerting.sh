#!/bin/bash

# SuperNet Alerting Setup Script
# Configures Prometheus, Alertmanager, and notification channels

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
COMPOSE_FILE="compose/alerting.yaml"
PROMETHEUS_CONFIG="compose/prometheus-alerting.yml"
ALERTMANAGER_CONFIG="compose/alertmanager.yml"
ALERT_RULES="compose/alert-rules.yml"

# Helper functions
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Create alerting stack compose file
create_alerting_stack() {
    log_info "Creating alerting stack configuration..."
    
    cat > "$COMPOSE_FILE" << 'EOF'
version: '3.8'

# SuperNet Alerting Stack
# Prometheus + Alertmanager + Grafana with alerting rules

services:
  # Prometheus with alerting rules
  prometheus-alerting:
    image: prom/prometheus:latest
    container_name: supernet-prometheus-alerting
    hostname: prometheus-alerting
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
      - '--storage.tsdb.path=/prometheus'
      - '--web.console.libraries=/etc/prometheus/console_libraries'
      - '--web.console.templates=/etc/prometheus/consoles'
      - '--storage.tsdb.retention.time=200h'
      - '--web.enable-lifecycle'
      - '--web.enable-admin-api'
      - '--alertmanager.url=http://alertmanager:9093'
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus-alerting.yml:/etc/prometheus/prometheus.yml:ro
      - ./alert-rules.yml:/etc/prometheus/alert-rules.yml:ro
      - prometheus-alerting-data:/prometheus
    networks:
      - supernet-alerting
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:9090/-/healthy"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 30s

  # Alertmanager
  alertmanager:
    image: prom/alertmanager:latest
    container_name: supernet-alertmanager
    hostname: alertmanager
    command:
      - '--config.file=/etc/alertmanager/alertmanager.yml'
      - '--storage.path=/alertmanager'
      - '--web.external-url=http://localhost:9093'
      - '--web.route-prefix=/'
      - '--cluster.listen-address=0.0.0.0:9094'
    ports:
      - "9093:9093"
      - "9094:9094"
    volumes:
      - ./alertmanager.yml:/etc/alertmanager/alertmanager.yml:ro
      - alertmanager-data:/alertmanager
    networks:
      - supernet-alerting
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:9093/-/healthy"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 30s

  # Grafana with alerting
  grafana-alerting:
    image: grafana/grafana:latest
    container_name: supernet-grafana-alerting
    hostname: grafana-alerting
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=supernet
      - GF_USERS_ALLOW_SIGN_UP=false
      - GF_INSTALL_PLUGINS=grafana-piechart-panel
      - GF_ALERTING_ENABLED=true
      - GF_UNIFIED_ALERTING_ENABLED=true
    ports:
      - "3001:3000"
    volumes:
      - grafana-alerting-data:/var/lib/grafana
      - ./grafana/dashboards:/etc/grafana/provisioning/dashboards:ro
      - ./grafana/datasources:/etc/grafana/provisioning/datasources:ro
      - ./grafana/alerting:/etc/grafana/provisioning/alerting:ro
    networks:
      - supernet-alerting
    restart: unless-stopped
    depends_on:
      - prometheus-alerting
      - alertmanager

  # Webhook receiver for testing
  webhook-receiver:
    image: alpine:latest
    container_name: supernet-webhook-receiver
    hostname: webhook-receiver
    command: |
      sh -c "
        apk add --no-cache curl netcat-openbsd
        echo 'Starting webhook receiver on port 8080...'
        while true; do
          {
            echo 'HTTP/1.1 200 OK'
            echo 'Content-Type: application/json'
            echo ''
            echo '{\"status\": \"received\", \"timestamp\": \"'$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)'\"}'
          } | nc -l -p 8080 -q 1
        done
      "
    ports:
      - "8080:8080"
    networks:
      - supernet-alerting
    restart: unless-stopped

volumes:
  prometheus-alerting-data:
    driver: local
  alertmanager-data:
    driver: local
  grafana-alerting-data:
    driver: local

networks:
  supernet-alerting:
    driver: bridge
    ipam:
      config:
        - subnet: 172.22.0.0/16
EOF

    log_success "Alerting stack configuration created"
}

# Create Prometheus configuration with alerting
create_prometheus_config() {
    log_info "Creating Prometheus configuration with alerting..."
    
    cat > "$PROMETHEUS_CONFIG" << 'EOF'
global:
  scrape_interval: 15s
  evaluation_interval: 15s
  external_labels:
    cluster: 'supernet-localnet'
    environment: 'development'

# Alertmanager configuration
alerting:
  alertmanagers:
    - static_configs:
        - targets:
          - alertmanager:9093

# Load alerting rules
rule_files:
  - "alert-rules.yml"

# Scrape configurations
scrape_configs:
  # Prometheus itself
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  # Alertmanager
  - job_name: 'alertmanager'
    static_configs:
      - targets: ['alertmanager:9093']

  # SuperNet Validators
  - job_name: 'avalanchego'
    static_configs:
      - targets: 
        - 'host.docker.internal:9650'
        - 'host.docker.internal:9652'
        - 'host.docker.internal:9654'
        - 'host.docker.internal:9656'
        - 'host.docker.internal:9658'
    metrics_path: '/ext/metrics'
    scrape_interval: 10s

  # SuperNet Faucet
  - job_name: 'faucet'
    static_configs:
      - targets: ['host.docker.internal:3000']
    metrics_path: '/metrics'
    scrape_interval: 15s

  # Grafana
  - job_name: 'grafana'
    static_configs:
      - targets: ['grafana-alerting:3000']
    metrics_path: '/metrics'
    scrape_interval: 30s

  # Chaos Controller
  - job_name: 'chaos-controller'
    static_configs:
      - targets: ['host.docker.internal:8080']
    metrics_path: '/metrics'
    scrape_interval: 30s

  # Node Exporter (if available)
  - job_name: 'node'
    static_configs:
      - targets: ['host.docker.internal:9100']
    scrape_interval: 15s
EOF

    log_success "Prometheus configuration created"
}

# Create Grafana provisioning for alerting
create_grafana_alerting() {
    log_info "Creating Grafana alerting configuration..."
    
    mkdir -p compose/grafana/alerting
    
    # Notification policies
    cat > compose/grafana/alerting/notification-policies.yaml << 'EOF'
apiVersion: 1

policies:
  - orgId: 1
    receiver: default-receiver
    group_by: ['grafana_folder', 'alertname']
    group_wait: 10s
    group_interval: 5m
    repeat_interval: 12h
    routes:
      - receiver: slack-supernet-ops
        matchers:
          - alertname =~ ".*TPS.*"
        group_wait: 30s
        repeat_interval: 15m
      - receiver: pagerduty-critical
        matchers:
          - severity = critical
        group_wait: 0s
        repeat_interval: 5m
EOF

    # Contact points
    cat > compose/grafana/alerting/contact-points.yaml << 'EOF'
apiVersion: 1

contactPoints:
  - orgId: 1
    name: default-receiver
    receivers:
      - uid: default-receiver-uid
        type: email
        settings:
          addresses: ops@supernet.io
          subject: 'Grafana Alert: {{ .GroupLabels.alertname }}'

  - orgId: 1
    name: slack-supernet-ops
    receivers:
      - uid: slack-supernet-ops-uid
        type: slack
        settings:
          url: 'https://hooks.slack.com/services/YOUR/SLACK/WEBHOOK'
          channel: '#supernet-ops'
          username: 'Grafana'
          title: 'SuperNet Alert: {{ .GroupLabels.alertname }}'
          text: |
            {{ range .Alerts }}
            **{{ .Labels.alertname }}**
            {{ .Annotations.summary }}
            {{ .Annotations.description }}
            {{ end }}

  - orgId: 1
    name: pagerduty-critical
    receivers:
      - uid: pagerduty-critical-uid
        type: pagerduty
        settings:
          integrationKey: 'YOUR_PAGERDUTY_INTEGRATION_KEY'
          severity: 'critical'
          summary: 'SuperNet Critical Alert: {{ .GroupLabels.alertname }}'
EOF

    log_success "Grafana alerting configuration created"
}

# Test alerting configuration
test_alerting() {
    log_info "Testing alerting configuration..."
    
    # Test Prometheus config
    if docker run --rm -v "$(pwd)/$PROMETHEUS_CONFIG":/etc/prometheus/prometheus.yml prom/prometheus:latest promtool check config /etc/prometheus/prometheus.yml; then
        log_success "Prometheus configuration is valid"
    else
        log_error "Prometheus configuration is invalid"
        return 1
    fi
    
    # Test alert rules
    if docker run --rm -v "$(pwd)/$ALERT_RULES":/etc/prometheus/alert-rules.yml prom/prometheus:latest promtool check rules /etc/prometheus/alert-rules.yml; then
        log_success "Alert rules are valid"
    else
        log_error "Alert rules are invalid"
        return 1
    fi
    
    # Test Alertmanager config
    if docker run --rm -v "$(pwd)/$ALERTMANAGER_CONFIG":/etc/alertmanager/alertmanager.yml prom/alertmanager:latest amtool check-config /etc/alertmanager/alertmanager.yml; then
        log_success "Alertmanager configuration is valid"
    else
        log_error "Alertmanager configuration is invalid"
        return 1
    fi
}

# Start alerting stack
start_alerting() {
    log_info "Starting alerting stack..."
    
    docker-compose -f "$COMPOSE_FILE" up -d
    
    # Wait for services to be ready
    log_info "Waiting for services to be ready..."
    sleep 30
    
    # Check service health
    local services=("prometheus-alerting:9090" "alertmanager:9093" "grafana-alerting:3000")
    local healthy_services=0
    
    for service in "${services[@]}"; do
        local name="${service%%:*}"
        local port="${service#*:}"
        
        if curl -s -f "http://localhost:$port" > /dev/null; then
            log_success "$name is healthy"
            ((healthy_services++))
        else
            log_warning "$name is not responding"
        fi
    done
    
    log_info "Alerting stack: $healthy_services/${#services[@]} services healthy"
}

# Send test alert
send_test_alert() {
    log_info "Sending test alert..."
    
    local test_alert=$(cat << 'EOF'
[{
  "labels": {
    "alertname": "TestAlert",
    "severity": "warning",
    "service": "supernet-test",
    "instance": "test-instance"
  },
  "annotations": {
    "summary": "SuperNet Test Alert",
    "description": "This is a test alert to verify the alerting system is working correctly"
  }
}]
EOF
)
    
    if curl -X POST http://localhost:9093/api/v1/alerts \
        -H "Content-Type: application/json" \
        -d "$test_alert"; then
        log_success "Test alert sent successfully"
    else
        log_error "Failed to send test alert"
    fi
}

# Show alerting status
show_status() {
    log_info "Alerting system status:"
    
    echo ""
    echo "🔗 Service URLs:"
    echo "  • Prometheus: http://localhost:9090"
    echo "  • Alertmanager: http://localhost:9093"
    echo "  • Grafana: http://localhost:3001 (admin/supernet)"
    echo "  • Webhook Receiver: http://localhost:8080"
    
    echo ""
    echo "📊 Service Status:"
    docker-compose -f "$COMPOSE_FILE" ps
    
    echo ""
    echo "🚨 Active Alerts:"
    curl -s http://localhost:9093/api/v1/alerts | jq -r '.data[] | select(.status.state == "active") | .labels.alertname' 2>/dev/null || echo "No active alerts"
}

# Show help
show_help() {
    echo "SuperNet Alerting Setup Script"
    echo ""
    echo "Usage: $0 <command>"
    echo ""
    echo "Commands:"
    echo "  setup     Create alerting configuration files"
    echo "  test      Test configuration validity"
    echo "  start     Start alerting stack"
    echo "  stop      Stop alerting stack"
    echo "  status    Show alerting system status"
    echo "  alert     Send test alert"
    echo "  help      Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 setup && $0 test && $0 start"
    echo "  $0 alert"
    echo "  $0 status"
}

# Main command handling
case "${1:-}" in
    setup)
        create_alerting_stack
        create_prometheus_config
        create_grafana_alerting
        ;;
    test)
        test_alerting
        ;;
    start)
        start_alerting
        ;;
    stop)
        docker-compose -f "$COMPOSE_FILE" down
        ;;
    status)
        show_status
        ;;
    alert)
        send_test_alert
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        log_error "Unknown command: ${1:-}"
        echo ""
        show_help
        exit 1
        ;;
esac
