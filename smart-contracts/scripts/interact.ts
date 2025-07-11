import { ethers } from "hardhat";
import { KeyValueManager } from "../typechain-types";
import * as fs from "fs";
import * as path from "path";

interface DeploymentInfo {
  contracts: {
    KeyValueManager: {
      address: string;
      deployer: string;
      version: string;
    };
  };
  roles: {
    admin: string;
    writer: string;
    reader: string;
  };
}

async function main() {
  console.log("🔧 SuperNet Smart Contract Interaction Tool");
  console.log("==========================================");

  // Get network information
  const network = await ethers.provider.getNetwork();
  console.log(`🌐 Network: ${network.name} (Chain ID: ${network.chainId})`);

  // Load deployment information
  const deploymentFile = path.join(__dirname, '../deployments', `${network.name}-${network.chainId}.json`);
  
  if (!fs.existsSync(deploymentFile)) {
    console.error(`❌ Deployment file not found: ${deploymentFile}`);
    console.log("Please deploy the contract first using: npm run deploy:local");
    process.exit(1);
  }

  const deploymentInfo: DeploymentInfo = JSON.parse(fs.readFileSync(deploymentFile, 'utf8'));
  const contractAddress = deploymentInfo.contracts.KeyValueManager.address;

  console.log(`📋 Contract Address: ${contractAddress}`);

  // Connect to the deployed contract
  const [signer] = await ethers.getSigners();
  const keyValueManager: KeyValueManager = await ethers.getContractAt("KeyValueManager", contractAddress, signer);

  console.log(`👤 Interacting as: ${signer.address}`);

  // Check if user has required roles
  const adminRole = await keyValueManager.ADMIN_ROLE();
  const writerRole = await keyValueManager.WRITER_ROLE();
  const readerRole = await keyValueManager.READER_ROLE();

  const hasAdminRole = await keyValueManager.hasRole(adminRole, signer.address);
  const hasWriterRole = await keyValueManager.hasRole(writerRole, signer.address);
  const hasReaderRole = await keyValueManager.hasRole(readerRole, signer.address);

  console.log("\n🔑 Role Status:");
  console.log(`   Admin: ${hasAdminRole ? '✅' : '❌'}`);
  console.log(`   Writer: ${hasWriterRole ? '✅' : '❌'}`);
  console.log(`   Reader: ${hasReaderRole ? '✅' : '❌'}`);

  // Interactive menu
  await interactiveMenu(keyValueManager, { hasAdminRole, hasWriterRole, hasReaderRole });
}

async function interactiveMenu(
  contract: KeyValueManager, 
  permissions: { hasAdminRole: boolean; hasWriterRole: boolean; hasReaderRole: boolean }
) {
  const readline = require('readline');
  const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout
  });

  function question(prompt: string): Promise<string> {
    return new Promise((resolve) => {
      rl.question(prompt, resolve);
    });
  }

  while (true) {
    console.log("\n📋 Available Actions:");
    console.log("1. Set key-value pair");
    console.log("2. Get value by key");
    console.log("3. Check if key exists");
    console.log("4. Delete key");
    console.log("5. Get all keys");
    console.log("6. Batch set operations");
    console.log("7. Grant role to address");
    console.log("8. Revoke role from address");
    console.log("9. Pause/Unpause contract");
    console.log("10. View contract info");
    console.log("0. Exit");

    const choice = await question("\nSelect an action (0-10): ");

    try {
      switch (choice) {
        case "1":
          await handleSetOperation(contract, permissions.hasWriterRole, question);
          break;
        case "2":
          await handleGetOperation(contract, permissions.hasReaderRole, question);
          break;
        case "3":
          await handleExistsOperation(contract, permissions.hasReaderRole, question);
          break;
        case "4":
          await handleDeleteOperation(contract, permissions.hasWriterRole, question);
          break;
        case "5":
          await handleGetAllKeysOperation(contract, permissions.hasReaderRole);
          break;
        case "6":
          await handleBatchSetOperation(contract, permissions.hasWriterRole, question);
          break;
        case "7":
          await handleGrantRoleOperation(contract, permissions.hasAdminRole, question);
          break;
        case "8":
          await handleRevokeRoleOperation(contract, permissions.hasAdminRole, question);
          break;
        case "9":
          await handlePauseOperation(contract, permissions.hasAdminRole, question);
          break;
        case "10":
          await handleViewContractInfo(contract);
          break;
        case "0":
          console.log("👋 Goodbye!");
          rl.close();
          return;
        default:
          console.log("❌ Invalid choice. Please try again.");
      }
    } catch (error) {
      console.error("❌ Operation failed:", error);
    }
  }
}

async function handleSetOperation(contract: KeyValueManager, hasPermission: boolean, question: Function) {
  if (!hasPermission) {
    console.log("❌ You don't have WRITER_ROLE permission");
    return;
  }

  const keyInput = await question("Enter key (string): ");
  const valueInput = await question("Enter value (string): ");

  const key = ethers.keccak256(ethers.toUtf8Bytes(keyInput));
  const value = ethers.toUtf8Bytes(valueInput);

  console.log("🔄 Setting key-value pair...");
  const tx = await contract.set(key, value);
  const receipt = await tx.wait();

  console.log(`✅ Set operation successful!`);
  console.log(`   Transaction Hash: ${tx.hash}`);
  console.log(`   Gas Used: ${receipt?.gasUsed}`);
}

async function handleGetOperation(contract: KeyValueManager, hasPermission: boolean, question: Function) {
  if (!hasPermission) {
    console.log("❌ You don't have READER_ROLE permission");
    return;
  }

  const keyInput = await question("Enter key (string): ");
  const key = ethers.keccak256(ethers.toUtf8Bytes(keyInput));

  console.log("🔄 Getting value...");
  const value = await contract.get(key);
  const valueString = ethers.toUtf8String(value);

  console.log(`✅ Retrieved value: "${valueString}"`);
  console.log(`   Raw bytes: ${ethers.hexlify(value)}`);
}

async function handleExistsOperation(contract: KeyValueManager, hasPermission: boolean, question: Function) {
  if (!hasPermission) {
    console.log("❌ You don't have READER_ROLE permission");
    return;
  }

  const keyInput = await question("Enter key (string): ");
  const key = ethers.keccak256(ethers.toUtf8Bytes(keyInput));

  console.log("🔄 Checking if key exists...");
  const exists = await contract.exists(key);

  console.log(`✅ Key exists: ${exists}`);
}

async function handleDeleteOperation(contract: KeyValueManager, hasPermission: boolean, question: Function) {
  if (!hasPermission) {
    console.log("❌ You don't have WRITER_ROLE permission");
    return;
  }

  const keyInput = await question("Enter key to delete (string): ");
  const key = ethers.keccak256(ethers.toUtf8Bytes(keyInput));

  console.log("🔄 Deleting key...");
  const tx = await contract.deleteKey(key);
  const receipt = await tx.wait();

  console.log(`✅ Delete operation successful!`);
  console.log(`   Transaction Hash: ${tx.hash}`);
  console.log(`   Gas Used: ${receipt?.gasUsed}`);
}

async function handleGetAllKeysOperation(contract: KeyValueManager, hasPermission: boolean) {
  if (!hasPermission) {
    console.log("❌ You don't have READER_ROLE permission");
    return;
  }

  console.log("🔄 Getting all keys...");
  const keys = await contract.getAllKeys();

  console.log(`✅ Found ${keys.length} keys:`);
  keys.forEach((key, index) => {
    console.log(`   ${index + 1}. ${key}`);
  });
}

async function handleBatchSetOperation(contract: KeyValueManager, hasPermission: boolean, question: Function) {
  if (!hasPermission) {
    console.log("❌ You don't have WRITER_ROLE permission");
    return;
  }

  const countInput = await question("How many key-value pairs to set? ");
  const count = parseInt(countInput);

  if (isNaN(count) || count <= 0 || count > 10) {
    console.log("❌ Invalid count. Please enter a number between 1 and 10.");
    return;
  }

  const pairs = [];
  for (let i = 0; i < count; i++) {
    const keyInput = await question(`Enter key ${i + 1}: `);
    const valueInput = await question(`Enter value ${i + 1}: `);
    
    pairs.push({
      key: ethers.keccak256(ethers.toUtf8Bytes(keyInput)),
      value: ethers.toUtf8Bytes(valueInput)
    });
  }

  console.log("🔄 Executing batch set operation...");
  const tx = await contract.batchSet(pairs);
  const receipt = await tx.wait();

  console.log(`✅ Batch set operation successful!`);
  console.log(`   Transaction Hash: ${tx.hash}`);
  console.log(`   Gas Used: ${receipt?.gasUsed}`);
}

async function handleGrantRoleOperation(contract: KeyValueManager, hasPermission: boolean, question: Function) {
  if (!hasPermission) {
    console.log("❌ You don't have ADMIN_ROLE permission");
    return;
  }

  const address = await question("Enter address to grant role to: ");
  const roleChoice = await question("Enter role (1=ADMIN, 2=WRITER, 3=READER): ");

  let role: string;
  switch (roleChoice) {
    case "1":
      role = await contract.ADMIN_ROLE();
      break;
    case "2":
      role = await contract.WRITER_ROLE();
      break;
    case "3":
      role = await contract.READER_ROLE();
      break;
    default:
      console.log("❌ Invalid role choice");
      return;
  }

  console.log("🔄 Granting role...");
  const tx = await contract.grantRole(role, address);
  await tx.wait();

  console.log(`✅ Role granted successfully!`);
}

async function handleRevokeRoleOperation(contract: KeyValueManager, hasPermission: boolean, question: Function) {
  if (!hasPermission) {
    console.log("❌ You don't have ADMIN_ROLE permission");
    return;
  }

  const address = await question("Enter address to revoke role from: ");
  const roleChoice = await question("Enter role (1=ADMIN, 2=WRITER, 3=READER): ");

  let role: string;
  switch (roleChoice) {
    case "1":
      role = await contract.ADMIN_ROLE();
      break;
    case "2":
      role = await contract.WRITER_ROLE();
      break;
    case "3":
      role = await contract.READER_ROLE();
      break;
    default:
      console.log("❌ Invalid role choice");
      return;
  }

  console.log("🔄 Revoking role...");
  const tx = await contract.revokeRole(role, address);
  await tx.wait();

  console.log(`✅ Role revoked successfully!`);
}

async function handlePauseOperation(contract: KeyValueManager, hasPermission: boolean, question: Function) {
  if (!hasPermission) {
    console.log("❌ You don't have ADMIN_ROLE permission");
    return;
  }

  const isPaused = await contract.paused();
  const action = isPaused ? "unpause" : "pause";
  
  const confirm = await question(`Contract is currently ${isPaused ? 'paused' : 'active'}. ${action}? (y/N): `);
  
  if (confirm.toLowerCase() !== 'y') {
    console.log("❌ Operation cancelled");
    return;
  }

  console.log(`🔄 ${action}ing contract...`);
  const tx = isPaused ? await contract.unpause() : await contract.pause();
  await tx.wait();

  console.log(`✅ Contract ${action}d successfully!`);
}

async function handleViewContractInfo(contract: KeyValueManager) {
  console.log("\n📋 Contract Information:");
  
  const version = await contract.version();
  const isPaused = await contract.paused();
  const address = await contract.getAddress();
  
  console.log(`   Address: ${address}`);
  console.log(`   Version: ${version}`);
  console.log(`   Status: ${isPaused ? 'Paused' : 'Active'}`);
  
  const adminRole = await contract.ADMIN_ROLE();
  const writerRole = await contract.WRITER_ROLE();
  const readerRole = await contract.READER_ROLE();
  
  console.log(`   Admin Role: ${adminRole}`);
  console.log(`   Writer Role: ${writerRole}`);
  console.log(`   Reader Role: ${readerRole}`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ Interaction failed:", error);
    process.exit(1);
  });
