// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../contracts/KeyValueManager.sol";

/**
 * @title Deploy Script for SuperNet Smart Contracts
 * @dev Foundry deployment script for KeyValueManager contract
 */
contract DeployScript is Script {
    KeyValueManager public keyValueManager;
    
    function run() external {
        console.log("=== SuperNet Smart Contract Deployment ===");
        
        // Get deployer private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deployer address:", deployer);
        console.log("Deployer balance:", deployer.balance);
        
        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy KeyValueManager with deployer as admin
        console.log("Deploying KeyValueManager...");
        keyValueManager = new KeyValueManager(deployer);
        
        console.log("KeyValueManager deployed to:", address(keyValueManager));
        console.log("Contract version:", keyValueManager.version());
        
        // Verify admin role
        bytes32 adminRole = keyValueManager.ADMIN_ROLE();
        bool hasAdminRole = keyValueManager.hasRole(adminRole, deployer);
        console.log("Admin role granted:", hasAdminRole);
        
        // Test basic functionality
        testBasicFunctionality();
        
        vm.stopBroadcast();
        
        console.log("=== Deployment Completed Successfully ===");
        console.log("Contract Address:", address(keyValueManager));
        console.log("Admin Address:", deployer);
    }
    
    function testBasicFunctionality() internal {
        console.log("Testing basic functionality...");
        
        bytes32 testKey = keccak256("foundry-deployment-test");
        bytes memory testValue = "Hello from Foundry!";
        
        try keyValueManager.set(testKey, testValue) {
            console.log("✓ Set operation successful");
        } catch {
            console.log("✗ Set operation failed");
            return;
        }
        
        try keyValueManager.exists(testKey) returns (bool exists) {
            console.log("✓ Exists check:", exists);
        } catch {
            console.log("✗ Exists check failed");
        }
        
        try keyValueManager.get(testKey) returns (bytes memory value) {
            console.log("✓ Get operation successful, length:", value.length);
        } catch {
            console.log("✗ Get operation failed");
        }
        
        try keyValueManager.deleteKey(testKey) {
            console.log("✓ Delete operation successful");
        } catch {
            console.log("✗ Delete operation failed");
        }
    }
}
