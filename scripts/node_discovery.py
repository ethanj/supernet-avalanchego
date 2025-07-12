#!/usr/bin/env python3
"""
SuperNet Node Discovery Service
Dynamically discovers node IDs and IP addresses from running validators
"""

import json
import subprocess
import sys
import time
from pathlib import Path
from typing import Dict, List, Optional

import requests
import yaml


class NodeDiscovery:
    def __init__(self, config_path: str = None):
        """Initialize node discovery with configuration"""
        if config_path is None:
            script_dir = Path(__file__).parent.absolute()
            config_path = script_dir.parent / "config" / "localnet-config.yaml"

        self.config = self._load_config(config_path)
        self.network_name = self.config["network"]["name"]
        self.validator_count = self.config["validators"]["count"]
        self.discovery_timeout = self.config["bootstrap"]["discovery_timeout"]

    def _load_config(self, config_path: Path) -> Dict:
        """Load configuration file"""
        try:
            with open(config_path, "r") as f:
                return yaml.safe_load(f)
        except Exception as e:
            print(f"Error loading config: {e}")
            sys.exit(1)

    def get_container_ip(self, container_name: str) -> Optional[str]:
        """Get IP address of a Docker container"""
        try:
            # Use JSON output to avoid template parsing issues with network names containing hyphens
            cmd = ["docker", "inspect", container_name]
            result = subprocess.run(cmd, capture_output=True, text=True, check=True)
            import json

            container_data = json.loads(result.stdout)[0]

            # Look through all networks to find one with an IP address
            networks = container_data.get("NetworkSettings", {}).get("Networks", {})
            for network_name, network_info in networks.items():
                ip = network_info.get("IPAddress", "")
                if ip:
                    return ip

            print(f"Warning: No IP address found for {container_name} in any network")
            return None

        except subprocess.CalledProcessError as e:
            print(f"Error getting IP for {container_name}: {e}")
            return None
        except (json.JSONDecodeError, KeyError, IndexError) as e:
            print(f"Error parsing container data for {container_name}: {e}")
            return None

    def get_node_id(self, container_name: str, port: int = 9650) -> Optional[str]:
        """Get node ID from a running validator"""
        try:
            # Use localhost with mapped port (more reliable than container IP)
            validator_num = int(container_name.split("-")[-1])
            host_port = self.config["ports"]["start_http"] + (validator_num - 1) * 2
            url = f"http://localhost:{host_port}/ext/info"

            # Use proper JSON-RPC request
            payload = {"jsonrpc": "2.0", "method": "info.getNodeID", "id": 1}

            response = requests.post(url, json=payload, timeout=10)
            if response.status_code == 200:
                data = response.json()
                return data.get("result", {}).get("nodeID")

            # Fallback to container IP if localhost fails
            container_ip = self.get_container_ip(container_name)
            if container_ip:
                url = f"http://{container_ip}:{port}/ext/info"
                response = requests.post(url, json=payload, timeout=5)
                if response.status_code == 200:
                    data = response.json()
                    return data.get("result", {}).get("nodeID")

        except Exception as e:
            print(f"Error getting node ID for {container_name}: {e}")
        return None

    def discover_all_nodes(self) -> Dict[str, Dict[str, str]]:
        """Discover all running validator nodes"""
        # Reload config to get current validator count
        self.reload_config()
        nodes = {}

        for i in range(1, self.validator_count + 1):
            container_name = f"supernet-validator-{i}"

            print(f"Discovering {container_name}...")

            # Get container IP
            ip = self.get_container_ip(container_name)
            if not ip:
                print(f"  Warning: Could not get IP for {container_name}")
                continue

            # Get node ID
            node_id = self.get_node_id(container_name)
            if not node_id:
                print(f"  Warning: Could not get node ID for {container_name}")
                continue

            nodes[container_name] = {
                "node_id": node_id,
                "ip": ip,
                "internal_port": self.config["validators"]["base_config"][
                    "staking_port"
                ],
                "external_port": self.config["ports"]["start_staking"] + (i - 1) * 2,
                "http_port": self.config["ports"]["start_http"] + (i - 1) * 2,
                "validator_num": i,
            }

            print(f"  ✓ Node ID: {node_id}")
            print(f"  ✓ IP: {ip}")

        return nodes

    def reload_config(self):
        """Reload configuration from file"""
        script_dir = Path(__file__).parent.absolute()
        config_path = script_dir.parent / "config" / "localnet-config.yaml"
        self.config = self._load_config(config_path)
        self.network_name = self.config["network"]["name"]
        self.validator_count = self.config["validators"]["count"]
        self.discovery_timeout = self.config["bootstrap"]["discovery_timeout"]

    def wait_for_nodes(
        self, target_count: Optional[int] = None
    ) -> Dict[str, Dict[str, str]]:
        """Wait for nodes to become available and return their information"""
        if target_count is None:
            # Reload config to get current validator count
            self.reload_config()
            target_count = self.validator_count

        print(f"Waiting for {target_count} validators to become available...")

        start_time = time.time()
        while time.time() - start_time < self.discovery_timeout:
            nodes = self.discover_all_nodes()

            if len(nodes) >= target_count:
                print(f"✓ Successfully discovered {len(nodes)} validators")
                return nodes

            print(f"Found {len(nodes)}/{target_count} validators, waiting...")
            time.sleep(5)

        raise TimeoutError(
            f"Failed to discover {target_count} validators within {self.discovery_timeout} seconds"
        )

    def get_bootstrap_list(self, exclude_validator: int = None) -> List[str]:
        """Get bootstrap list for a specific validator"""
        nodes = self.discover_all_nodes()
        bootstrap_list = []

        max_bootstrap = self.config["bootstrap"]["max_bootstrap_peers"]

        for container_name, node_info in nodes.items():
            validator_num = node_info["validator_num"]

            # Skip the validator itself and only include earlier validators
            if exclude_validator and validator_num >= exclude_validator:
                continue

            # Add to bootstrap list
            bootstrap_entry = f"{node_info['ip']}:{node_info['internal_port']}"
            bootstrap_list.append(bootstrap_entry)

            # Limit bootstrap peers
            if len(bootstrap_list) >= max_bootstrap:
                break

        return bootstrap_list

    def export_node_info(self, output_path: str = None) -> str:
        """Export node information to JSON file"""
        if output_path is None:
            script_dir = Path(__file__).parent.absolute()
            output_path = script_dir.parent / "localdata" / "node_discovery.json"

        nodes = self.discover_all_nodes()

        # Ensure output directory exists
        Path(output_path).parent.mkdir(parents=True, exist_ok=True)

        # Add metadata
        export_data = {
            "timestamp": time.time(),
            "validator_count": len(nodes),
            "network_name": self.network_name,
            "nodes": nodes,
        }

        with open(output_path, "w") as f:
            json.dump(export_data, f, indent=2)

        print(f"Node information exported to: {output_path}")
        return str(output_path)

    def print_summary(self):
        """Print a summary of discovered nodes"""
        nodes = self.discover_all_nodes()

        if not nodes:
            print("No validators discovered!")
            return

        print(f"\n{'='*60}")
        print("SuperNet LocalNet Node Discovery Summary")
        print(f"{'='*60}")
        print(f"Network: {self.network_name}")
        print(f"Validators discovered: {len(nodes)}/{self.validator_count}")
        print()

        for container_name, node_info in sorted(nodes.items()):
            print(f"Validator {node_info['validator_num']}:")
            print(f"  Container: {container_name}")
            print(f"  Node ID: {node_info['node_id']}")
            print(f"  IP: {node_info['ip']}")
            print(f"  Staking Port: {node_info['ip']}:{node_info['internal_port']}")
            print(f"  HTTP API: http://localhost:{node_info['http_port']}")
            print()


def main():
    """Main function for CLI usage"""
    discovery = NodeDiscovery()

    if len(sys.argv) > 1:
        command = sys.argv[1]

        if command == "discover":
            discovery.print_summary()
        elif command == "export":
            output_path = sys.argv[2] if len(sys.argv) > 2 else None
            discovery.export_node_info(output_path)
        elif command == "wait":
            target_count = int(sys.argv[2]) if len(sys.argv) > 2 else None
            try:
                nodes = discovery.wait_for_nodes(target_count)
                print(f"Successfully waited for {len(nodes)} validators")
                discovery.print_summary()
            except TimeoutError as e:
                print(f"Error: {e}")
                sys.exit(1)
        elif command == "bootstrap":
            exclude = int(sys.argv[2]) if len(sys.argv) > 2 else None
            bootstrap_list = discovery.get_bootstrap_list(exclude)
            print(",".join(bootstrap_list))
        else:
            print(f"Unknown command: {command}")
            sys.exit(1)
    else:
        # Default behavior
        discovery.print_summary()


if __name__ == "__main__":
    main()
