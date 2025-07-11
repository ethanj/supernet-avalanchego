#!/usr/bin/env python3

"""
KV Precompile ABI Documentation Generator
Auto-generates docs/abi/kvstore.md from ABI and NatSpec comments
"""

import json
import os
import sys
from datetime import datetime

# Configuration
ABI_FILE = "core/subnet-evm/precompile/contracts/kvstore/contract.abi"
OUTPUT_FILE = "docs/abi/kvstore.md"
CONTRACT_ADDRESS = "0x0300000000000000000000000000000000000001"
VERSION = "v1.0.0-phase1-alpha"
SPEC_VERSION = "v0.9"

# Gas costs from contract.go
GAS_COSTS = {
    "set": {"base": 20000, "per_byte": 68},
    "get": {"base": 800, "per_byte": 68},
    "exists": {"base": 400, "per_byte": 0},
    "delete": {"base": 5000, "per_byte": 0},
    "keys": {"base": 2000, "per_key": 400},
}

# Storage limits
STORAGE_LIMITS = {
    "max_value_size": 32768,  # 32KB
    "max_account_size": 1048576,  # 1MB
    "max_keys_returned": 100,
}


def load_abi():
    """Load ABI from file"""
    try:
        with open(ABI_FILE, "r") as f:
            return json.load(f)
    except FileNotFoundError:
        print(f"Error: ABI file not found: {ABI_FILE}")
        sys.exit(1)
    except json.JSONDecodeError as e:
        print(f"Error: Invalid JSON in ABI file: {e}")
        sys.exit(1)


def format_function_signature(func):
    """Format function signature for documentation"""
    inputs = ", ".join([f"{inp['type']} {inp['name']}" for inp in func["inputs"]])
    outputs = func["outputs"][0]["type"] if func["outputs"] else "void"
    return f"{func['name']}({inputs}) → {outputs}"


def format_gas_cost(func_name):
    """Format gas cost information"""
    if func_name not in GAS_COSTS:
        return "Variable gas cost"

    cost = GAS_COSTS[func_name]
    if cost.get("per_byte", 0) > 0:
        return f"Base: {cost['base']:,} gas, Per byte: {cost['per_byte']} gas"
    elif cost.get("per_key", 0) > 0:
        return f"Base: {cost['base']:,} gas, Per key: {cost['per_key']} gas"
    else:
        return f"Fixed: {cost['base']:,} gas"


def generate_function_docs(functions):
    """Generate documentation for all functions"""
    docs = []

    for func in functions:
        name = func["name"]
        signature = format_function_signature(func)
        gas_cost = format_gas_cost(name)

        # Function header
        docs.append(f"#### `{signature}`")
        docs.append("")

        # Description based on function name
        descriptions = {
            "set": "Stores a value associated with a key.",
            "get": "Retrieves the value associated with a key.",
            "exists": "Checks if a key exists in the store.",
            "delete": "Removes a key-value pair from the store.",
            "keys": "Returns all keys currently stored (limited to first 100).",
        }

        docs.append(descriptions.get(name, "Performs a KV operation."))
        docs.append("")

        # Parameters
        if func["inputs"]:
            docs.append("**Parameters:**")
            for inp in func["inputs"]:
                docs.append(f"- `{inp['name']}` ({inp['type']}): Parameter description")
            docs.append("")

        # Returns
        if func["outputs"]:
            docs.append("**Returns:**")
            for out in func["outputs"]:
                docs.append(f"- `{out['type']}`: Return value description")
            docs.append("")

        # Gas cost
        docs.append("**Gas Cost:**")
        docs.append(f"- {gas_cost}")
        docs.append("")

        # Events (for state-changing functions)
        if func["stateMutability"] == "nonpayable":
            if name == "set":
                docs.append("**Events Emitted:**")
                docs.append(
                    "- `KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed sender)`"
                )
                docs.append("")
            elif name == "delete":
                docs.append("**Events Emitted:**")
                docs.append(
                    "- `KeyDeleted(bytes32 indexed key, address indexed sender)`"
                )
                docs.append("")

        docs.append("")

    return "\n".join(docs)


def generate_event_docs(events):
    """Generate documentation for events"""
    docs = []

    for event in events:
        docs.append(f"#### `{event['name']}`")
        docs.append("")
        docs.append("Emitted when a key-value operation occurs.")
        docs.append("")
        docs.append("```solidity")

        # Format event signature
        inputs = []
        for inp in event["inputs"]:
            indexed = "indexed " if inp.get("indexed") else ""
            inputs.append(f"    {inp['type']} {indexed}{inp['name']}")

        docs.append(f"event {event['name']}(")
        docs.append(",\n".join(inputs))
        docs.append(");")
        docs.append("```")
        docs.append("")

        # Parameters
        docs.append("**Parameters:**")
        for inp in event["inputs"]:
            docs.append(f"- `{inp['name']}`: Event parameter description")
        docs.append("")

    return "\n".join(docs)


def generate_gas_table():
    """Generate gas cost table"""
    table = [
        "| Operation | Base Gas | Variable Gas | Total Formula |",
        "|-----------|----------|--------------|---------------|",
    ]

    for op, cost in GAS_COSTS.items():
        base = f"{cost['base']:,}"
        if cost.get("per_byte", 0) > 0:
            variable = f"{cost['per_byte']} per byte"
            formula = f"`{cost['base']:,} + (value.length * {cost['per_byte']})`"
        elif cost.get("per_key", 0) > 0:
            variable = f"{cost['per_key']} per key"
            formula = f"`{cost['base']:,} + (keyCount * {cost['per_key']})`"
        else:
            variable = "0"
            formula = f"`{cost['base']:,}`"

        table.append(f"| `{op}` | {base} | {variable} | {formula} |")

    return "\n".join(table)


def generate_documentation():
    """Generate complete documentation"""
    abi = load_abi()

    # Separate functions and events
    functions = [item for item in abi if item["type"] == "function"]
    events = [item for item in abi if item["type"] == "event"]

    # Generate timestamp
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S UTC")

    # Build documentation
    doc_parts = [
        "# KV Precompile API Documentation",
        "",
        f"**Version**: {VERSION}",
        f"**Contract Address**: `{CONTRACT_ADDRESS}`",
        f"**Generated**: {timestamp}",
        "",
        "## Overview",
        "",
        "The KV (Key-Value) precompile provides efficient on-chain storage and retrieval operations for SuperNet's Context Passport system. It implements a gas-optimized key-value store with support for arbitrary byte data.",
        "",
        "## Contract Interface",
        "",
        "### Functions",
        "",
        generate_function_docs(functions),
        "### Events",
        "",
        generate_event_docs(events),
        "## Gas Cost Table",
        "",
        generate_gas_table(),
        "",
        "## Storage Limits",
        "",
        f"- **Maximum Value Size**: {STORAGE_LIMITS['max_value_size']:,} bytes ({STORAGE_LIMITS['max_value_size']//1024}KB)",
        f"- **Maximum Account Storage**: {STORAGE_LIMITS['max_account_size']:,} bytes ({STORAGE_LIMITS['max_account_size']//1024//1024}MB)",
        f"- **Maximum Keys Returned**: {STORAGE_LIMITS['max_keys_returned']} keys per `keys()` call",
        "",
        "---",
        "",
        f"**Generated from**: `{ABI_FILE}`",
        f"**Last Updated**: {timestamp}",
        f"**Specification Version**: {SPEC_VERSION}",
        f"**Implementation Version**: {VERSION}",
    ]

    return "\n".join(doc_parts)


def main():
    """Main function"""
    print("Generating KV Precompile API documentation...")

    # Ensure output directory exists
    os.makedirs(os.path.dirname(OUTPUT_FILE), exist_ok=True)

    # Generate documentation
    documentation = generate_documentation()

    # Write to file
    with open(OUTPUT_FILE, "w") as f:
        f.write(documentation)

    print(f"✅ Documentation generated: {OUTPUT_FILE}")
    print(f"📄 Lines: {len(documentation.splitlines())}")
    print(f"📊 Size: {len(documentation)} bytes")


if __name__ == "__main__":
    main()
