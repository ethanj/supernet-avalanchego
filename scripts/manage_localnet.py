#!/usr/bin/env python3
"""
SuperNet LocalNet Management Script
Provides a unified interface for managing the dynamic localnet
"""

import argparse
import subprocess
import sys
import time
from pathlib import Path

import yaml

# Import our local modules
sys.path.append(str(Path(__file__).parent))
from generate_compose import main as generate_compose_main
from node_discovery import NodeDiscovery


class LocalNetManager:
    def __init__(self, config_path: str = None):
        """Initialize the LocalNet manager"""
        if config_path is None:
            script_dir = Path(__file__).parent.absolute()
            config_path = script_dir.parent / "config" / "localnet-config.yaml"

        self.config_path = Path(config_path)
        self.project_root = self.config_path.parent.parent
        self.compose_file = self.project_root / "compose" / "localnet.yaml"

        # Load configuration
        with open(self.config_path, "r") as f:
            self.config = yaml.safe_load(f)

        self.discovery = NodeDiscovery(str(self.config_path))

    def generate_compose(self) -> bool:
        """Generate the docker-compose file"""
        print("Generating docker-compose file...")
        try:
            # Save current sys.argv and replace with our parameters
            original_argv = sys.argv.copy()
            sys.argv = [
                "generate_compose.py",
                str(self.config_path),
                str(self.compose_file),
            ]

            generate_compose_main()

            # Restore original sys.argv
            sys.argv = original_argv

            print(f"✓ Generated compose file: {self.compose_file}")
            return True
        except Exception as e:
            print(f"✗ Error generating compose file: {e}")
            return False

    def start_network(self, wait_for_startup: bool = True) -> bool:
        """Start the localnet"""
        print(
            f"Starting SuperNet LocalNet with {self.config['validators']['count']} validators..."
        )

        # Generate compose file first
        if not self.generate_compose():
            return False

        try:
            # Start the network
            cmd = ["docker-compose", "-f", str(self.compose_file), "up", "-d"]
            result = subprocess.run(cmd, check=True, capture_output=True, text=True)

            print("✓ Docker containers started")

            if wait_for_startup:
                print("Waiting for validators to become ready...")
                try:
                    self.discovery.wait_for_nodes()
                    print("✓ All validators are ready")

                    # Display network summary
                    self.discovery.print_summary()

                    return True
                except TimeoutError as e:
                    print(f"✗ Timeout waiting for validators: {e}")
                    return False

            return True

        except subprocess.CalledProcessError as e:
            print(f"✗ Error starting network: {e}")
            print(f"stdout: {e.stdout}")
            print(f"stderr: {e.stderr}")
            return False

    def stop_network(self) -> bool:
        """Stop the localnet"""
        print("Stopping SuperNet LocalNet...")

        if not self.compose_file.exists():
            print(f"✗ Compose file not found: {self.compose_file}")
            return False

        try:
            cmd = ["docker-compose", "-f", str(self.compose_file), "down"]
            result = subprocess.run(cmd, check=True, capture_output=True, text=True)

            print("✓ Network stopped")
            return True

        except subprocess.CalledProcessError as e:
            print(f"✗ Error stopping network: {e}")
            return False

    def restart_network(self) -> bool:
        """Restart the localnet"""
        print("Restarting SuperNet LocalNet...")

        if not self.stop_network():
            return False

        # Wait a moment for cleanup
        time.sleep(2)

        return self.start_network()

    def status(self) -> bool:
        """Show network status"""
        print("SuperNet LocalNet Status")
        print("=" * 50)

        # Check if compose file exists
        if not self.compose_file.exists():
            print("✗ Compose file not found - run 'generate' or 'start' first")
            return False

        # Check container status
        try:
            cmd = ["docker-compose", "-f", str(self.compose_file), "ps"]
            result = subprocess.run(cmd, check=True, capture_output=True, text=True)
            print("Container Status:")
            print(result.stdout)
        except subprocess.CalledProcessError as e:
            print(f"✗ Error checking container status: {e}")

        # Check validator discovery
        try:
            self.discovery.print_summary()
            return True
        except Exception as e:
            print(f"Note: Could not discover running validators: {e}")
            return False

    def scale_validators(self, new_count: int) -> bool:
        """Scale the number of validators"""
        current_count = self.config["validators"]["count"]

        if new_count == current_count:
            print(f"Validator count is already {new_count}")
            return True

        print(f"Scaling validators from {current_count} to {new_count}...")

        # Update configuration
        self.config["validators"]["count"] = new_count

        # Write updated config
        with open(self.config_path, "w") as f:
            yaml.dump(self.config, f, default_flow_style=False, sort_keys=False)

        print(f"✓ Updated configuration to {new_count} validators")

        # Check if network is currently running
        try:
            cmd = ["docker-compose", "-f", str(self.compose_file), "ps", "-q"]
            result = subprocess.run(cmd, capture_output=True, text=True)
            containers_running = bool(result.stdout.strip())
        except:
            containers_running = False

        if containers_running:
            print("Network is running - restart required for changes to take effect")
            return self.restart_network()
        else:
            print("Network is not running - changes will take effect on next start")
            return self.generate_compose()

    def logs(self, service: str = None, follow: bool = False) -> bool:
        """Show logs from the network"""
        if not self.compose_file.exists():
            print("✗ Compose file not found")
            return False

        cmd = ["docker-compose", "-f", str(self.compose_file), "logs"]

        if follow:
            cmd.append("-f")

        if service:
            cmd.append(service)

        try:
            subprocess.run(cmd, check=True)
            return True
        except subprocess.CalledProcessError as e:
            print(f"✗ Error showing logs: {e}")
            return False

    def cleanup(self, remove_volumes: bool = False) -> bool:
        """Clean up the network and optionally remove volumes"""
        print("Cleaning up SuperNet LocalNet...")

        if self.compose_file.exists():
            cmd = ["docker-compose", "-f", str(self.compose_file), "down"]
            if remove_volumes:
                cmd.extend(["-v", "--remove-orphans"])
                print("  Removing volumes and orphaned containers...")

            try:
                subprocess.run(cmd, check=True)
                print("✓ Containers stopped and removed")
            except subprocess.CalledProcessError as e:
                print(f"Warning: Error during cleanup: {e}")

        # Clean up generated files
        if self.compose_file.exists():
            self.compose_file.unlink()
            print("✓ Generated compose file removed")

        # Clean up discovery data
        discovery_file = self.project_root / "localdata" / "node_discovery.json"
        if discovery_file.exists():
            discovery_file.unlink()
            print("✓ Discovery data removed")

        print("✓ Cleanup complete")
        return True


def main():
    """Main CLI interface"""
    parser = argparse.ArgumentParser(description="SuperNet LocalNet Management")
    parser.add_argument("--config", "-c", help="Configuration file path")

    subparsers = parser.add_subparsers(dest="command", help="Available commands")

    # Generate command
    subparsers.add_parser("generate", help="Generate docker-compose file")

    # Start command
    start_parser = subparsers.add_parser("start", help="Start the localnet")
    start_parser.add_argument(
        "--no-wait", action="store_true", help="Don't wait for startup"
    )

    # Stop command
    subparsers.add_parser("stop", help="Stop the localnet")

    # Restart command
    subparsers.add_parser("restart", help="Restart the localnet")

    # Status command
    subparsers.add_parser("status", help="Show network status")

    # Scale command
    scale_parser = subparsers.add_parser("scale", help="Scale number of validators")
    scale_parser.add_argument("count", type=int, help="Number of validators")

    # Discovery command
    subparsers.add_parser("discover", help="Discover running validators")

    # Logs command
    logs_parser = subparsers.add_parser("logs", help="Show logs")
    logs_parser.add_argument(
        "service", nargs="?", help="Specific service to show logs for"
    )
    logs_parser.add_argument(
        "-f", "--follow", action="store_true", help="Follow log output"
    )

    # Cleanup command
    cleanup_parser = subparsers.add_parser("cleanup", help="Clean up network and files")
    cleanup_parser.add_argument(
        "--volumes", action="store_true", help="Also remove volumes"
    )

    args = parser.parse_args()

    if not args.command:
        parser.print_help()
        return

    # Initialize manager
    try:
        manager = LocalNetManager(args.config)
    except Exception as e:
        print(f"Error initializing manager: {e}")
        sys.exit(1)

    # Execute command
    success = False

    if args.command == "generate":
        success = manager.generate_compose()
    elif args.command == "start":
        success = manager.start_network(wait_for_startup=not args.no_wait)
    elif args.command == "stop":
        success = manager.stop_network()
    elif args.command == "restart":
        success = manager.restart_network()
    elif args.command == "status":
        success = manager.status()
    elif args.command == "scale":
        success = manager.scale_validators(args.count)
    elif args.command == "discover":
        manager.discovery.print_summary()
        success = True
    elif args.command == "logs":
        success = manager.logs(args.service, args.follow)
    elif args.command == "cleanup":
        success = manager.cleanup(args.volumes)

    sys.exit(0 if success else 1)


if __name__ == "__main__":
    main()
