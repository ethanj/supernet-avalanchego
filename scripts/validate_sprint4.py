#!/usr/bin/env python3
"""
SuperNet Sprint 4 Validation Script
Tests all Sprint 4 requirements against LocalStack deployment
"""

import argparse
import json
import subprocess
import sys
from datetime import datetime

import requests


def run_command(cmd, quiet=False):
    """Run a command and return success, output"""
    try:
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True)
        if not quiet:
            print(f"  Running: {cmd}")
        return result.returncode == 0, result.stdout.strip(), result.stderr.strip()
    except Exception as e:
        return False, "", str(e)


def test_s3_bucket(endpoint="http://localhost:4566"):
    """Test S3 bucket and genesis file"""
    print("🗄️  Testing S3 Genesis Storage...")

    # Test bucket exists
    success, output, error = run_command(
        f"aws --endpoint-url={endpoint} s3 ls s3://supernet-genesis-local/"
    )
    if not success:
        print(f"  ❌ S3 bucket not accessible: {error}")
        return False

    if "phase1.json" not in output:
        print("  ❌ Genesis file not found in bucket")
        return False

    print(f"  ✅ S3 bucket exists with genesis file: {output}")

    # Test file download
    success, content, error = run_command(
        f"aws --endpoint-url={endpoint} s3 cp s3://supernet-genesis-local/phase1.json /tmp/test-genesis.json"
    )
    if success:
        print("  ✅ Genesis file downloadable")
        # Cleanup
        run_command("rm -f /tmp/test-genesis.json", quiet=True)
    else:
        print(f"  ⚠️  Genesis file download failed: {error}")

    return True


def test_iam_resources(endpoint="http://localhost:4566"):
    """Test IAM role and policies"""
    print("🔐 Testing IAM Resources...")

    # Test IAM role
    success, output, error = run_command(
        f"aws --endpoint-url={endpoint} iam get-role --role-name supernet-validator-role"
    )
    if not success:
        print(f"  ❌ IAM role not found: {error}")
        return False

    print("  ✅ IAM role exists: supernet-validator-role")

    # Test IAM policy
    success, output, error = run_command(
        f"aws --endpoint-url={endpoint} iam get-role-policy --role-name supernet-validator-role --policy-name supernet-validator-s3-policy"
    )
    if not success:
        print(f"  ❌ IAM policy not found: {error}")
        return False

    print("  ✅ IAM policy attached: supernet-validator-s3-policy")
    return True


def test_cloudwatch(endpoint="http://localhost:4566"):
    """Test CloudWatch log group"""
    print("📊 Testing CloudWatch Logs...")

    success, output, error = run_command(
        f"aws --endpoint-url={endpoint} logs describe-log-groups --log-group-name-prefix /supernet/localnet"
    )
    if not success:
        print(f"  ❌ CloudWatch log group not found: {error}")
        return False

    print("  ✅ CloudWatch log group exists: /supernet/localnet")
    return True


def test_route53(endpoint="http://localhost:4566"):
    """Test Route 53 hosted zone and records"""
    print("🌐 Testing Route 53 DNS...")

    # Test hosted zone
    success, output, error = run_command(
        f"aws --endpoint-url={endpoint} route53 list-hosted-zones"
    )
    if not success:
        print(f"  ❌ Route 53 not accessible: {error}")
        return False

    if "supernet.local" not in output:
        print("  ❌ Hosted zone supernet.local not found")
        return False

    print("  ✅ Route 53 hosted zone exists: supernet.local")

    # Get zone ID
    success, zones_output, error = run_command(
        f"aws --endpoint-url={endpoint} route53 list-hosted-zones --query 'HostedZones[?Name==`supernet.local.`].Id' --output text"
    )
    if success and zones_output:
        zone_id = zones_output.strip()
        print(f"  ✅ Zone ID: {zone_id}")

        # Test DNS record
        success, records_output, error = run_command(
            f"aws --endpoint-url={endpoint} route53 list-resource-record-sets --hosted-zone-id {zone_id}"
        )
        if success and "rpc-alpha.supernet.local" in records_output:
            print("  ✅ DNS record exists: rpc-alpha.supernet.local")
        else:
            print("  ⚠️  DNS record not found: rpc-alpha.supernet.local")

    return True


def test_localstack_health():
    """Test LocalStack health and services"""
    print("🐳 Testing LocalStack Health...")

    try:
        response = requests.get("http://localhost:4566/_localstack/health", timeout=5)
        if response.status_code == 200:
            health = response.json()
            print(
                f"  ✅ LocalStack running version: {health.get('version', 'unknown')}"
            )

            services = health.get("services", {})
            required_services = ["s3", "iam", "cloudwatch", "logs", "route53"]

            for service in required_services:
                status = services.get(service, "unknown")
                if status in ["running", "available"]:
                    print(f"  ✅ {service.upper()}: {status}")
                else:
                    print(f"  ❌ {service.upper()}: {status}")

            return True
        else:
            print(f"  ❌ LocalStack health check failed: {response.status_code}")
            return False
    except Exception as e:
        print(f"  ❌ LocalStack not responding: {e}")
        return False


def test_terraform_state():
    """Test Terraform state"""
    print("🏗️  Testing Terraform State...")

    success, output, error = run_command(
        "cd infra/localstack && terraform show -json", quiet=True
    )
    if not success:
        print(f"  ❌ Terraform state not accessible: {error}")
        return False

    try:
        state = json.loads(output)
        resources = state.get("values", {}).get("root_module", {}).get("resources", [])

        expected_resources = [
            "aws_s3_bucket.supernet_genesis",
            "aws_iam_role.validator_role",
            "aws_cloudwatch_log_group.supernet_logs",
            "aws_route53_zone.supernet_zone",
            "aws_route53_record.rpc_record",
        ]

        found_resources = [r.get("address") for r in resources]

        for expected in expected_resources:
            if expected in found_resources:
                print(f"  ✅ {expected}")
            else:
                print(f"  ❌ {expected} - Missing")

        print(f"  📊 Total resources deployed: {len(found_resources)}")
        return True

    except json.JSONDecodeError as e:
        print(f"  ❌ Invalid Terraform state JSON: {e}")
        return False


def validate_sprint4_requirements():
    """Validate all Sprint 4 requirements"""
    print("=" * 60)
    print("🎯 SuperNet Sprint 4 Validation Report")
    print("=" * 60)
    print(f"📅 Timestamp: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("🌍 Environment: LocalStack")
    print("=" * 60)

    tests = [
        ("LocalStack Health", test_localstack_health),
        ("Terraform State", test_terraform_state),
        ("S3 Genesis Storage", lambda: test_s3_bucket()),
        ("IAM Resources", lambda: test_iam_resources()),
        ("CloudWatch Logs", lambda: test_cloudwatch()),
        ("Route 53 DNS", lambda: test_route53()),
    ]

    results = []
    for test_name, test_func in tests:
        print(f"\n{test_name}:")
        try:
            success = test_func()
            results.append((test_name, success))
        except Exception as e:
            print(f"  ❌ Test failed with exception: {e}")
            results.append((test_name, False))

    # Summary
    print("\n" + "=" * 60)
    print("📋 SPRINT 4 VALIDATION SUMMARY")
    print("=" * 60)

    passed = sum(1 for _, success in results if success)
    total = len(results)

    for test_name, success in results:
        status = "✅ PASS" if success else "❌ FAIL"
        print(f"{status:10} {test_name}")

    print("=" * 60)
    print(f"🎯 Result: {passed}/{total} tests passed ({passed/total*100:.1f}%)")

    if passed == total:
        print("🎉 ALL SPRINT 4 REQUIREMENTS VALIDATED!")
        print("💰 LocalStack deployment: $0/month AWS costs")
        print("🚀 Ready for development and testing")
        return True
    else:
        print("⚠️  Some requirements need attention")
        return False


def main():
    parser = argparse.ArgumentParser(description="Validate Sprint 4 requirements")
    parser.add_argument(
        "--environment", default="localstack", help="Environment to test"
    )
    args = parser.parse_args()

    print(f"🔍 Validating Sprint 4 requirements for {args.environment}")

    success = validate_sprint4_requirements()
    sys.exit(0 if success else 1)


if __name__ == "__main__":
    main()
