#!/usr/bin/env python3
"""
SuperNet LocalNet Compose Generator
Generates docker-compose.yaml dynamically based on config/localnet-config.yaml
"""

import sys
from pathlib import Path
from typing import Any, Dict

import yaml


def load_config(config_path: str) -> Dict[str, Any]:
    """Load configuration from YAML file"""
    try:
        with open(config_path, "r") as f:
            return yaml.safe_load(f)
    except FileNotFoundError:
        print(f"Error: Configuration file {config_path} not found")
        sys.exit(1)
    except yaml.YAMLError as e:
        print(f"Error parsing configuration file: {e}")
        sys.exit(1)


def generate_validator_service(
    config: Dict[str, Any], validator_num: int, total_validators: int
) -> Dict[str, Any]:
    """Generate a single validator service configuration"""

    base_config = config["validators"]["base_config"]
    ports_config = config["ports"]
    network_name = config["network"]["name"]

    # Calculate ports (increment by 2 for each validator)
    http_port = ports_config["start_http"] + (validator_num - 1) * 2
    staking_port = ports_config["start_staking"] + (validator_num - 1) * 2

    # Generate bootstrap IPs (connect to all previous validators)
    bootstrap_ips = []
    if validator_num > 1:
        max_bootstrap = min(
            validator_num - 1, config["bootstrap"]["max_bootstrap_peers"]
        )
        for i in range(max(1, validator_num - max_bootstrap), validator_num):
            bootstrap_ips.append(f"avalanchego-{i}:{base_config['staking_port']}")

    bootstrap_ips_str = ",".join(bootstrap_ips)

    # Generate depends_on list
    depends_on = []
    if validator_num > 1:
        for i in range(1, validator_num):
            depends_on.append(f"avalanchego-{i}")

    # Build service configuration
    service = {
        "image": base_config["image"],
        "container_name": f"supernet-validator-{validator_num}",
        "hostname": f"avalanchego-{validator_num}",
        "ports": [
            f"{http_port}:{base_config['http_port']}",
            f"{staking_port}:{base_config['staking_port']}",
        ],
        "volumes": [f"avalanchego-{validator_num}-data:/root/.avalanchego"],
        "environment": [
            f"AVAGO_NETWORK_ID={base_config['network_id']}",
            f"AVAGO_HTTP_HOST={base_config['http_host']}",
            f"AVAGO_HTTP_PORT={base_config['http_port']}",
            f"AVAGO_STAKING_PORT={base_config['staking_port']}",
            f"AVAGO_PUBLIC_IP={base_config['public_ip']}",
            f"AVAGO_DB_DIR={base_config['db_dir']}",
            f"AVAGO_LOG_LEVEL={base_config['log_level']}",
            f"AVAGO_API_METRICS_ENABLED={str(base_config['api_metrics_enabled']).lower()}",
        ],
        "command": [
            "/avalanchego/build/avalanchego",
            f"--network-id={base_config['network_id']}",
            f"--http-host={base_config['http_host']}",
            f"--http-port={base_config['http_port']}",
            f"--staking-port={base_config['staking_port']}",
            f"--public-ip={base_config['public_ip']}",
            f"--db-dir={base_config['db_dir']}",
            f"--log-level={base_config['log_level']}",
            f"--api-metrics-enabled={str(base_config['api_metrics_enabled']).lower()}",
            f"--snow-sample-size={base_config['snow_sample_size']}",
            f"--snow-quorum-size={base_config['snow_quorum_size']}",
            f"--snow-commit-threshold={base_config['snow_commit_threshold']}",
        ],
        "healthcheck": {
            "test": [
                "CMD",
                "curl",
                "-f",
                f"http://localhost:{base_config['http_port']}/ext/health",
            ],
            "interval": base_config["healthcheck"]["interval"],
            "timeout": base_config["healthcheck"]["timeout"],
            "retries": base_config["healthcheck"]["retries"],
            "start_period": base_config["healthcheck"]["start_period"],
        },
        "networks": [network_name],
        "restart": base_config["restart_policy"],
    }

    # For local networks, validators can discover each other automatically
    # We don't need to set bootstrap configuration for local development
    # This avoids the "set bootstrap-ips but didn't set bootstrap-ids" error

    # Add depends_on if not the first validator
    if depends_on:
        service["depends_on"] = depends_on

    return service


def generate_prometheus_service(config: Dict[str, Any]) -> Dict[str, Any]:
    """Generate Prometheus monitoring service"""

    if not config["monitoring"]["prometheus"]["enabled"]:
        return None

    network_name = config["network"]["name"]
    validator_count = config["validators"]["count"]

    # Generate depends_on list for all validators
    depends_on = [f"avalanchego-{i}" for i in range(1, validator_count + 1)]

    return {
        "image": config["monitoring"]["prometheus"]["image"],
        "container_name": "supernet-prometheus",
        "hostname": "prometheus",
        "ports": [f"{config['ports']['prometheus']}:9090"],
        "volumes": [
            "./prometheus.yml:/etc/prometheus/prometheus.yml:ro",
            "prometheus-data:/prometheus",
        ],
        "command": [
            "--config.file=/etc/prometheus/prometheus.yml",
            "--storage.tsdb.path=/prometheus",
            "--web.console.libraries=/etc/prometheus/console_libraries",
            "--web.console.templates=/etc/prometheus/consoles",
            f"--storage.tsdb.retention.time={config['volumes']['prometheus_retention']}",
            "--web.enable-lifecycle",
            "--web.enable-admin-api",
        ],
        "networks": [network_name],
        "restart": "unless-stopped",
        "depends_on": depends_on,
    }


def generate_volumes(validator_count: int) -> Dict[str, Any]:
    """Generate volume definitions"""
    volumes = {}

    # Validator volumes
    for i in range(1, validator_count + 1):
        volumes[f"avalanchego-{i}-data"] = {"driver": "local"}

    # Prometheus volume
    volumes["prometheus-data"] = {"driver": "local"}

    return volumes


def generate_networks(config: Dict[str, Any]) -> Dict[str, Any]:
    """Generate network definitions"""
    return {
        config["network"]["name"]: {
            "driver": "bridge",
            "ipam": {"config": [{"subnet": config["network"]["subnet"]}]},
        }
    }


def generate_compose_file(config: Dict[str, Any]) -> Dict[str, Any]:
    """Generate complete docker-compose configuration"""

    validator_count = config["validators"]["count"]

    compose = {
        "services": {},
        "volumes": generate_volumes(validator_count),
        "networks": generate_networks(config),
    }

    # Add comment header
    compose["# Comment"] = (
        f"SuperNet LocalNet with {validator_count} validators - Generated automatically"
    )

    # Generate validator services
    for i in range(1, validator_count + 1):
        service_name = f"avalanchego-{i}"
        compose["services"][service_name] = generate_validator_service(
            config, i, validator_count
        )

    # Add Prometheus service if enabled
    prometheus_service = generate_prometheus_service(config)
    if prometheus_service:
        compose["services"]["prometheus"] = prometheus_service

    return compose


def main():
    """Main function"""
    # Get script directory and project root
    script_dir = Path(__file__).parent.absolute()
    project_root = script_dir.parent

    # Default paths
    config_path = project_root / "config" / "localnet-config.yaml"
    output_path = project_root / "compose" / "localnet.yaml"

    # Handle command line arguments
    if len(sys.argv) > 1:
        config_path = Path(sys.argv[1])
    if len(sys.argv) > 2:
        output_path = Path(sys.argv[2])

    print(f"Loading configuration from: {config_path}")
    config = load_config(str(config_path))

    print(f"Generating compose file for {config['validators']['count']} validators...")
    compose_config = generate_compose_file(config)

    # Ensure output directory exists
    output_path.parent.mkdir(parents=True, exist_ok=True)

    # Write the compose file
    with open(output_path, "w") as f:
        # Add header comment
        f.write("# SuperNet LocalNet Docker Compose - Generated Automatically\n")
        f.write(f"# Configuration: {config['validators']['count']} validators\n")
        f.write(f"# Generated from: {config_path}\n")
        f.write("#\n")
        f.write("# Usage:\n")
        f.write(f"#   docker-compose -f {output_path} up -d\n")
        f.write(f"#   docker-compose -f {output_path} down\n")
        f.write("\n")

        # Write YAML content (excluding our comment key)
        yaml_content = {k: v for k, v in compose_config.items() if k != "# Comment"}
        yaml.dump(yaml_content, f, default_flow_style=False, sort_keys=False)

    print(f"Generated docker-compose file: {output_path}")
    print(f"Validator count: {config['validators']['count']}")
    print(f"Network: {config['network']['name']}")
    print(
        f"Port range: {config['ports']['start_http']}-{config['ports']['start_http'] + (config['validators']['count'] - 1) * 2}"
    )


if __name__ == "__main__":
    main()
