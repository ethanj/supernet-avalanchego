#!/usr/bin/env python3
"""
SuperNet KV Precompile Genesis Generator

This script generates a genesis configuration for a 5-validator LocalNet
with the KV precompile enabled and properly configured.

Features:
- Embeds KV precompile address and gas schedule
- Allocates 5 funded validator keys with sufficient AVAX
- Configures proper network parameters for LocalNet
- Generates both P-Chain and C-Chain genesis configurations
"""

import hashlib
import json
import secrets
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Dict, List

# KV Precompile Configuration
KV_PRECOMPILE_ADDRESS = "0x0300000000000000000000000000000000000000"
KV_PRECOMPILE_GAS_SCHEDULE = {
    "set": 20000,  # Gas cost for set operation
    "get": 5000,  # Gas cost for get operation
    "delete": 15000,  # Gas cost for delete operation
    "exists": 3000,  # Gas cost for exists operation
    "keys": 10000,  # Gas cost for keys operation
}

# Network Configuration
NETWORK_ID = 99999
CHAIN_ID = 99999
INITIAL_SUPPLY = 360_000_000  # 360M AVAX (in AVAX units)
VALIDATOR_STAKE = 2_000  # 2K AVAX per validator
VALIDATOR_BALANCE = 10_000  # 10K AVAX balance per validator
DELEGATION_FEE = 20000  # 2% delegation fee (out of 1M)

# Timing Configuration
STAKING_DURATION = 365 * 24 * 60 * 60  # 1 year in seconds
START_TIME_OFFSET = 60  # Start staking 60 seconds from now


@dataclass
class ValidatorKey:
    """Represents a validator with all necessary keys and addresses"""

    node_id: str
    private_key: str
    public_key: str
    eth_address: str
    avax_address: str
    certificate_key: str
    signing_key: str


class GenesisGenerator:
    """Generates genesis configurations for SuperNet KV LocalNet"""

    def __init__(self):
        self.network_id = NETWORK_ID
        self.chain_id = CHAIN_ID
        self.start_time = int(time.time()) + START_TIME_OFFSET
        self.validators = self._generate_validators()

    def _generate_validators(self) -> List[ValidatorKey]:
        """Generate 5 validator keys with all necessary cryptographic material"""
        validators = []

        for _ in range(5):
            # Generate random private key (32 bytes)
            private_key = secrets.token_hex(32)

            # Generate node ID (20 bytes, prefixed with NodeID-)
            node_id_bytes = secrets.token_bytes(20)
            node_id = f"NodeID-{self._encode_cb58(node_id_bytes)}"

            # Generate Ethereum address (20 bytes, 0x prefixed)
            eth_address = f"0x{secrets.token_hex(20)}"

            # Generate AVAX address (bech32-like format)
            avax_address = f"X-local{secrets.token_hex(20)}"

            # Generate certificate and signing keys
            certificate_key = secrets.token_hex(32)
            signing_key = secrets.token_hex(32)

            # Derive public key (simplified - in real implementation would use secp256k1)
            public_key = hashlib.sha256(bytes.fromhex(private_key)).hexdigest()

            validator = ValidatorKey(
                node_id=node_id,
                private_key=private_key,
                public_key=public_key,
                eth_address=eth_address,
                avax_address=avax_address,
                certificate_key=certificate_key,
                signing_key=signing_key,
            )
            validators.append(validator)

        return validators

    def _encode_cb58(self, data: bytes) -> str:
        """Simplified CB58 encoding (for demo purposes)"""
        # In real implementation, would use proper CB58 encoding
        return hashlib.sha256(data).hexdigest()[:20]

    def generate_p_chain_genesis(self) -> Dict[str, Any]:
        """Generate P-Chain (Platform Chain) genesis configuration"""

        # Create allocations for each validator
        allocations = []
        initial_stakers = []

        for validator in self.validators:
            # Allocation for validator funds
            allocation = {
                "ethAddr": validator.eth_address,
                "avaxAddr": validator.avax_address,
                "initialAmount": VALIDATOR_BALANCE * 10**18,  # Convert to wei
                "unlockSchedule": [
                    {
                        "amount": VALIDATOR_BALANCE * 10**18,
                        "locktime": 0,  # Immediately available
                    }
                ],
            }
            allocations.append(allocation)

            # Initial staker configuration
            staker = {
                "nodeID": validator.node_id,
                "rewardAddress": validator.avax_address,
                "delegationFee": DELEGATION_FEE,
                "stakeAmount": VALIDATOR_STAKE * 10**18,  # Convert to wei
                "startTime": self.start_time,
                "endTime": self.start_time + STAKING_DURATION,
            }
            initial_stakers.append(staker)

        # P-Chain genesis configuration
        genesis_config = {
            "networkID": self.network_id,
            "allocations": allocations,
            "startTime": self.start_time,
            "initialStakeDuration": STAKING_DURATION,
            "initialStakeDurationOffset": 0,
            "initialStakedFunds": [
                validator.avax_address for validator in self.validators
            ],
            "initialStakers": initial_stakers,
            "cChainGenesis": json.dumps(self.generate_c_chain_genesis()),
            "message": f"SuperNet KV LocalNet Genesis - {len(self.validators)} Validators",
        }

        return genesis_config

    def generate_c_chain_genesis(self) -> Dict[str, Any]:
        """Generate C-Chain (Contract Chain) genesis configuration with KV precompile"""

        # Create account allocations for C-Chain
        alloc = {}
        for validator in self.validators:
            alloc[validator.eth_address] = {
                "balance": hex(VALIDATOR_BALANCE * 10**18)  # Convert to wei and hex
            }

        # KV Precompile configuration
        kv_precompile_config = {
            "blockTimestamp": 0,  # Enable from genesis
            "disable": False,
            "gasSchedule": KV_PRECOMPILE_GAS_SCHEDULE,
        }

        # Chain configuration with KV precompile
        chain_config = {
            "chainId": self.chain_id,
            "homesteadBlock": 0,
            "eip150Block": 0,
            "eip150Hash": "0x0000000000000000000000000000000000000000000000000000000000000000",
            "eip155Block": 0,
            "eip158Block": 0,
            "byzantiumBlock": 0,
            "constantinopleBlock": 0,
            "petersburgBlock": 0,
            "istanbulBlock": 0,
            "muirGlacierBlock": 0,
            "subnetEVMTimestamp": 0,
            "feeConfig": {
                "gasLimit": 15000000,
                "targetBlockRate": 2,
                "minBaseFee": 25000000000,
                "targetGas": 15000000,
                "baseFeeChangeDenominator": 36,
                "minBlockGasCost": 0,
                "maxBlockGasCost": 1000000,
                "blockGasCostStep": 200000,
            },
            "genesisPrecompiles": {KV_PRECOMPILE_ADDRESS: kv_precompile_config},
        }

        # C-Chain genesis
        c_chain_genesis = {
            "config": chain_config,
            "nonce": "0x0",
            "timestamp": hex(self.start_time),
            "extraData": "0x00",
            "gasLimit": "0xe4e1c0",  # 15M gas
            "difficulty": "0x0",
            "mixHash": "0x0000000000000000000000000000000000000000000000000000000000000000",
            "coinbase": "0x0000000000000000000000000000000000000000",
            "alloc": alloc,
            "airdropHash": "0x0000000000000000000000000000000000000000000000000000000000000000",
            "airdropAmount": None,
            "number": "0x0",
            "gasUsed": "0x0",
            "parentHash": "0x0000000000000000000000000000000000000000000000000000000000000000",
        }

        return c_chain_genesis

    def generate_validator_configs(self) -> List[Dict[str, Any]]:
        """Generate individual validator configuration files"""
        configs = []

        for i, validator in enumerate(self.validators):
            config = {
                "validator_id": i + 1,
                "node_id": validator.node_id,
                "staking_key": validator.private_key,
                "staking_certificate": validator.certificate_key,
                "signing_key": validator.signing_key,
                "eth_address": validator.eth_address,
                "avax_address": validator.avax_address,
                "initial_balance": VALIDATOR_BALANCE,
                "stake_amount": VALIDATOR_STAKE,
                "delegation_fee": DELEGATION_FEE / 10000,  # Convert to percentage
                "start_time": self.start_time,
                "end_time": self.start_time + STAKING_DURATION,
            }
            configs.append(config)

        return configs

    def save_genesis_files(self, output_dir: str = "genesis"):
        """Save all genesis files to the specified directory"""
        output_path = Path(output_dir)
        output_path.mkdir(exist_ok=True)

        # Save P-Chain genesis
        p_chain_genesis = self.generate_p_chain_genesis()
        with open(output_path / "genesis.json", "w") as f:
            json.dump(p_chain_genesis, f, indent=2)

        # Save C-Chain genesis separately
        c_chain_genesis = self.generate_c_chain_genesis()
        with open(output_path / "c_chain_genesis.json", "w") as f:
            json.dump(c_chain_genesis, f, indent=2)

        # Save validator configurations
        validator_configs = self.generate_validator_configs()
        with open(output_path / "validators.json", "w") as f:
            json.dump(validator_configs, f, indent=2)

        # Save network configuration summary
        network_config = {
            "network_id": self.network_id,
            "chain_id": self.chain_id,
            "start_time": self.start_time,
            "validator_count": len(self.validators),
            "kv_precompile_address": KV_PRECOMPILE_ADDRESS,
            "kv_gas_schedule": KV_PRECOMPILE_GAS_SCHEDULE,
            "validator_stake": VALIDATOR_STAKE,
            "validator_balance": VALIDATOR_BALANCE,
            "staking_duration": STAKING_DURATION,
        }
        with open(output_path / "network_config.json", "w") as f:
            json.dump(network_config, f, indent=2)

        print(f"✅ Genesis files generated in {output_path}/")
        print("   - genesis.json (P-Chain genesis)")
        print("   - c_chain_genesis.json (C-Chain genesis with KV precompile)")
        print("   - validators.json (Validator configurations)")
        print("   - network_config.json (Network summary)")
        print(f"\n🔧 KV Precompile Address: {KV_PRECOMPILE_ADDRESS}")
        print(f"🔧 Network ID: {self.network_id}")
        print(f"🔧 Chain ID: {self.chain_id}")
        print(f"🔧 Validators: {len(self.validators)}")


def main():
    """Main entry point"""
    import argparse

    parser = argparse.ArgumentParser(
        description="Generate SuperNet KV LocalNet Genesis"
    )
    parser.add_argument(
        "--output",
        "-o",
        default="genesis",
        help="Output directory for genesis files (default: genesis)",
    )
    parser.add_argument(
        "--network-id",
        type=int,
        default=NETWORK_ID,
        help=f"Network ID (default: {NETWORK_ID})",
    )
    parser.add_argument(
        "--chain-id", type=int, default=CHAIN_ID, help=f"Chain ID (default: {CHAIN_ID})"
    )

    args = parser.parse_args()

    print("🚀 SuperNet KV LocalNet Genesis Generator")
    print("=" * 50)

    # Create generator with custom network/chain IDs if specified
    generator = GenesisGenerator()
    if args.network_id != NETWORK_ID:
        generator.network_id = args.network_id
    if args.chain_id != CHAIN_ID:
        generator.chain_id = args.chain_id

    generator.save_genesis_files(args.output)

    print("\n🎉 Genesis generation completed successfully!")
    print(f"📁 Files saved to: {args.output}/")


if __name__ == "__main__":
    main()
