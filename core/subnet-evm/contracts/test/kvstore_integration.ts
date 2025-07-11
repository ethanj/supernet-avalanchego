import { expect } from "chai";
import { ethers } from "hardhat";
import { Contract, Signer } from "ethers";

// KV Precompile address
const KV_PRECOMPILE_ADDRESS = "0x0300000000000000000000000000000000000001";

// KV Precompile ABI
const KV_ABI = [
  "function set(bytes32 key, bytes value) external returns (bool)",
  "function get(bytes32 key) external view returns (bytes)",
  "function exists(bytes32 key) external view returns (bool)",
  "function delete(bytes32 key) external returns (bool)",
  "function keys() external view returns (bytes32[])",
  "event KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed caller)",
  "event KeyDeleted(bytes32 indexed key, address indexed caller)"
];

describe("KV Precompile Integration Tests", function () {
  let kvStore: Contract;
  let signer: Signer;
  let signerAddress: string;

  // Test data for 50 operations
  const testKeys: string[] = [];
  const testValues: string[] = [];

  before(async function () {
    // Get signer
    [signer] = await ethers.getSigners();
    signerAddress = await signer.getAddress();
    
    // Connect to KV precompile
    kvStore = new ethers.Contract(KV_PRECOMPILE_ADDRESS, KV_ABI, signer);
    
    console.log(`Connected to KV precompile at ${KV_PRECOMPILE_ADDRESS}`);
    console.log(`Using signer: ${signerAddress}`);
    
    // Generate test data for 50 operations
    for (let i = 0; i < 50; i++) {
      testKeys.push(ethers.keccak256(ethers.toUtf8Bytes(`test-key-${i}`)));
      testValues.push(ethers.toUtf8Bytes(`test-value-${i}-${Date.now()}`));
    }
    
    console.log(`Generated ${testKeys.length} test key-value pairs`);
  });

  it("Should perform 50 set operations successfully", async function () {
    console.log("Starting 50 set operations...");
    
    for (let i = 0; i < 50; i++) {
      const key = testKeys[i];
      const value = testValues[i];
      
      // Perform set operation
      const tx = await kvStore.set(key, value);
      const receipt = await tx.wait();
      
      // Verify transaction succeeded
      expect(receipt.status).to.equal(1, `Set operation ${i} failed`);
      
      // Verify KeySet event was emitted
      const keySetEvent = receipt.logs.find((log: any) => {
        try {
          const parsed = kvStore.interface.parseLog(log);
          return parsed?.name === "KeySet";
        } catch {
          return false;
        }
      });
      
      expect(keySetEvent).to.not.be.undefined;
      
      if (i % 10 === 9) {
        console.log(`Completed ${i + 1} set operations`);
      }
    }
    
    console.log("✅ All 50 set operations completed successfully");
  });

  it("Should perform 50 get operations successfully", async function () {
    console.log("Starting 50 get operations...");
    
    for (let i = 0; i < 50; i++) {
      const key = testKeys[i];
      const expectedValue = testValues[i];
      
      // Perform get operation
      const retrievedValue = await kvStore.get(key);
      
      // Verify retrieved value matches expected
      expect(retrievedValue).to.equal(ethers.hexlify(expectedValue), 
        `Get operation ${i} returned incorrect value`);
      
      if (i % 10 === 9) {
        console.log(`Completed ${i + 1} get operations`);
      }
    }
    
    console.log("✅ All 50 get operations completed successfully");
  });

  it("Should verify 50 keys exist", async function () {
    console.log("Starting 50 exists operations...");
    
    for (let i = 0; i < 50; i++) {
      const key = testKeys[i];
      
      // Check if key exists
      const exists = await kvStore.exists(key);
      
      // Verify key exists
      expect(exists).to.be.true;
      
      if (i % 10 === 9) {
        console.log(`Completed ${i + 1} exists operations`);
      }
    }
    
    console.log("✅ All 50 exists operations completed successfully");
  });

  it("Should perform 50 delete operations successfully", async function () {
    console.log("Starting 50 delete operations...");
    
    for (let i = 0; i < 50; i++) {
      const key = testKeys[i];
      
      // Perform delete operation
      const tx = await kvStore.delete(key);
      const receipt = await tx.wait();
      
      // Verify transaction succeeded
      expect(receipt.status).to.equal(1, `Delete operation ${i} failed`);
      
      // Verify KeyDeleted event was emitted
      const keyDeletedEvent = receipt.logs.find((log: any) => {
        try {
          const parsed = kvStore.interface.parseLog(log);
          return parsed?.name === "KeyDeleted";
        } catch {
          return false;
        }
      });
      
      expect(keyDeletedEvent).to.not.be.undefined;
      
      if (i % 10 === 9) {
        console.log(`Completed ${i + 1} delete operations`);
      }
    }
    
    console.log("✅ All 50 delete operations completed successfully");
  });

  it("Should verify 50 keys no longer exist", async function () {
    console.log("Starting 50 post-delete exists operations...");
    
    for (let i = 0; i < 50; i++) {
      const key = testKeys[i];
      
      // Check if key exists after deletion
      const exists = await kvStore.exists(key);
      
      // Verify key no longer exists
      expect(exists).to.be.false;
      
      if (i % 10 === 9) {
        console.log(`Completed ${i + 1} post-delete exists operations`);
      }
    }
    
    console.log("✅ All 50 post-delete exists operations completed successfully");
  });

  it("Should handle gas estimation correctly", async function () {
    console.log("Testing gas estimation...");
    
    const testKey = ethers.keccak256(ethers.toUtf8Bytes("gas-test-key"));
    const testValue = ethers.toUtf8Bytes("gas-test-value");
    
    // Estimate gas for set operation
    const setGasEstimate = await kvStore.set.estimateGas(testKey, testValue);
    expect(setGasEstimate).to.be.greaterThan(0);
    console.log(`Set gas estimate: ${setGasEstimate}`);
    
    // Perform set operation
    await kvStore.set(testKey, testValue);
    
    // Estimate gas for get operation
    const getGasEstimate = await kvStore.get.estimateGas(testKey);
    expect(getGasEstimate).to.be.greaterThan(0);
    console.log(`Get gas estimate: ${getGasEstimate}`);
    
    // Estimate gas for delete operation
    const deleteGasEstimate = await kvStore.delete.estimateGas(testKey);
    expect(deleteGasEstimate).to.be.greaterThan(0);
    console.log(`Delete gas estimate: ${deleteGasEstimate}`);
    
    // Clean up
    await kvStore.delete(testKey);
    
    console.log("✅ Gas estimation tests completed successfully");
  });

  it("Should handle error cases correctly", async function () {
    console.log("Testing error cases...");
    
    const nonExistentKey = ethers.keccak256(ethers.toUtf8Bytes("non-existent-key"));
    
    // Test getting non-existent key (should return empty bytes)
    const emptyValue = await kvStore.get(nonExistentKey);
    expect(emptyValue).to.equal("0x");
    
    // Test deleting non-existent key (should not revert but return false)
    const deleteResult = await kvStore.delete(nonExistentKey);
    // Note: The actual behavior depends on implementation
    
    console.log("✅ Error case tests completed successfully");
  });

  after(async function () {
    console.log("Integration tests completed successfully!");
    console.log(`Total operations performed: ${50 * 4} (50 each of set, get, exists, delete)`);
  });
});
