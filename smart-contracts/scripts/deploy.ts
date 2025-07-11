import { ethers } from "hardhat";
import { KeyValueManager } from "../typechain-types";

async function main() {
  console.log("🚀 Starting SuperNet Smart Contract Deployment");
  console.log("===============================================");

  // Get the deployer account
  const [deployer] = await ethers.getSigners();
  console.log(`📝 Deploying contracts with account: ${deployer.address}`);

  // Check balance
  const balance = await ethers.provider.getBalance(deployer.address);
  console.log(`💰 Account balance: ${ethers.formatEther(balance)} ETH`);

  // Get network information
  const network = await ethers.provider.getNetwork();
  console.log(`🌐 Network: ${network.name} (Chain ID: ${network.chainId})`);

  // Deploy KeyValueManager
  console.log("\n📦 Deploying KeyValueManager...");
  const KeyValueManagerFactory = await ethers.getContractFactory("KeyValueManager");
  
  // Deploy with deployer as admin
  const keyValueManager: KeyValueManager = await KeyValueManagerFactory.deploy(deployer.address);
  await keyValueManager.waitForDeployment();

  const contractAddress = await keyValueManager.getAddress();
  console.log(`✅ KeyValueManager deployed to: ${contractAddress}`);

  // Verify deployment
  console.log("\n🔍 Verifying deployment...");
  const version = await keyValueManager.version();
  console.log(`📋 Contract version: ${version}`);

  const adminRole = await keyValueManager.ADMIN_ROLE();
  const hasAdminRole = await keyValueManager.hasRole(adminRole, deployer.address);
  console.log(`👑 Admin role granted: ${hasAdminRole}`);

  // Setup additional roles if specified
  const writerRole = await keyValueManager.WRITER_ROLE();
  const readerRole = await keyValueManager.READER_ROLE();

  console.log("\n🔑 Role Information:");
  console.log(`   Admin Role: ${adminRole}`);
  console.log(`   Writer Role: ${writerRole}`);
  console.log(`   Reader Role: ${readerRole}`);

  // Test basic functionality
  console.log("\n🧪 Testing basic functionality...");
  try {
    const testKey = ethers.keccak256(ethers.toUtf8Bytes("deployment-test"));
    const testValue = ethers.toUtf8Bytes("Hello SuperNet!");

    // Test set operation
    console.log("   Setting test key-value pair...");
    const setTx = await keyValueManager.set(testKey, testValue);
    await setTx.wait();
    console.log("   ✅ Set operation successful");

    // Test exists operation
    const exists = await keyValueManager.exists(testKey);
    console.log(`   ✅ Key exists: ${exists}`);

    // Test get operation
    const retrievedValue = await keyValueManager.get(testKey);
    const retrievedString = ethers.toUtf8String(retrievedValue);
    console.log(`   ✅ Retrieved value: "${retrievedString}"`);

    // Test delete operation
    const deleteTx = await keyValueManager.deleteKey(testKey);
    await deleteTx.wait();
    console.log("   ✅ Delete operation successful");

    // Verify deletion
    const existsAfterDelete = await keyValueManager.exists(testKey);
    console.log(`   ✅ Key exists after delete: ${existsAfterDelete}`);

  } catch (error) {
    console.error("   ❌ Basic functionality test failed:", error);
  }

  // Get deployment transaction details
  const deploymentTx = keyValueManager.deploymentTransaction();
  if (deploymentTx) {
    console.log("\n📊 Deployment Transaction Details:");
    console.log(`   Transaction Hash: ${deploymentTx.hash}`);
    console.log(`   Gas Limit: ${deploymentTx.gasLimit}`);
    console.log(`   Gas Price: ${deploymentTx.gasPrice} wei`);
    
    const receipt = await deploymentTx.wait();
    if (receipt) {
      console.log(`   Gas Used: ${receipt.gasUsed}`);
      console.log(`   Block Number: ${receipt.blockNumber}`);
    }
  }

  // Save deployment information
  const deploymentInfo = {
    network: {
      name: network.name,
      chainId: Number(network.chainId),
    },
    contracts: {
      KeyValueManager: {
        address: contractAddress,
        deployer: deployer.address,
        version: version,
        deploymentBlock: deploymentTx?.blockNumber || 0,
        transactionHash: deploymentTx?.hash || "",
      }
    },
    roles: {
      admin: adminRole,
      writer: writerRole,
      reader: readerRole,
    },
    timestamp: new Date().toISOString(),
  };

  // Write deployment info to file
  const fs = require('fs');
  const path = require('path');
  
  const deploymentsDir = path.join(__dirname, '../deployments');
  if (!fs.existsSync(deploymentsDir)) {
    fs.mkdirSync(deploymentsDir, { recursive: true });
  }

  const deploymentFile = path.join(deploymentsDir, `${network.name}-${network.chainId}.json`);
  fs.writeFileSync(deploymentFile, JSON.stringify(deploymentInfo, null, 2));
  console.log(`\n💾 Deployment info saved to: ${deploymentFile}`);

  console.log("\n🎉 Deployment completed successfully!");
  console.log("=====================================");
  console.log(`📋 Contract Address: ${contractAddress}`);
  console.log(`👤 Admin: ${deployer.address}`);
  console.log(`🔗 Network: ${network.name} (${network.chainId})`);
  console.log(`📄 Version: ${version}`);

  // Instructions for next steps
  console.log("\n📚 Next Steps:");
  console.log("1. Grant WRITER_ROLE to addresses that need to write data");
  console.log("2. Grant READER_ROLE to addresses that need to read data");
  console.log("3. Test the contract with your application");
  console.log("4. Consider verifying the contract on a block explorer");
  
  console.log("\n🔧 Example commands:");
  console.log(`   Grant writer role: await contract.grantRole(await contract.WRITER_ROLE(), "0x...")`);
  console.log(`   Grant reader role: await contract.grantRole(await contract.READER_ROLE(), "0x...")`);
}

// Handle errors
main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ Deployment failed:", error);
    process.exit(1);
  });
