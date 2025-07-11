#!/usr/bin/env node

/**
 * KV Precompile Integration Test
 * 
 * This script tests the KV precompile functionality against a running subnet.
 * It verifies that Set/Get operations work correctly end-to-end.
 */

const { ethers } = require('ethers');

// Configuration
const RPC_URL = 'http://localhost:9650/ext/bc/C/rpc';
const PRECOMPILE_ADDRESS = '0x0300000000000000000000000000000000000001';

// KV Store ABI (simplified for testing)
const KV_STORE_ABI = [
    "function set(bytes32 key, bytes value) external returns (bool)",
    "function get(bytes32 key) external view returns (bytes)",
    "function exists(bytes32 key) external view returns (bool)",
    "function delete(bytes32 key) external returns (bool)",
    "event KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed caller)"
];

// Test data
const TEST_KEY = ethers.utils.formatBytes32String("test-key-1");
const TEST_VALUE = ethers.utils.toUtf8Bytes("Hello, SuperNet KV Store!");

async function main() {
    console.log('🧪 Starting KV Precompile Integration Test');
    console.log('==========================================');
    
    try {
        // Connect to the subnet
        console.log(`📡 Connecting to subnet at ${RPC_URL}...`);
        const provider = new ethers.providers.JsonRpcProvider(RPC_URL);
        
        // Check connection
        const network = await provider.getNetwork();
        console.log(`✅ Connected to network: ${network.name} (chainId: ${network.chainId})`);
        
        // Create a wallet for testing (using a well-known private key for local testing)
        const privateKey = '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027';
        const wallet = new ethers.Wallet(privateKey, provider);
        console.log(`👤 Using test wallet: ${wallet.address}`);
        
        // Check wallet balance
        const balance = await wallet.getBalance();
        console.log(`💰 Wallet balance: ${ethers.utils.formatEther(balance)} AVAX`);
        
        if (balance.isZero()) {
            throw new Error('Wallet has no balance. Please fund the test wallet.');
        }
        
        // Connect to the KV Store precompile
        console.log(`🔗 Connecting to KV Store precompile at ${PRECOMPILE_ADDRESS}...`);
        const kvStore = new ethers.Contract(PRECOMPILE_ADDRESS, KV_STORE_ABI, wallet);
        
        // Test 1: Check if key exists (should be false initially)
        console.log('\n📋 Test 1: Check if key exists (should be false)');
        const existsBefore = await kvStore.exists(TEST_KEY);
        console.log(`   Key exists before set: ${existsBefore}`);
        
        if (existsBefore) {
            console.log('   ⚠️  Key already exists, deleting first...');
            const deleteTx = await kvStore.delete(TEST_KEY);
            await deleteTx.wait();
            console.log('   ✅ Key deleted');
        }
        
        // Test 2: Set a key-value pair
        console.log('\n📋 Test 2: Set key-value pair');
        console.log(`   Key: ${TEST_KEY}`);
        console.log(`   Value: ${ethers.utils.toUtf8String(TEST_VALUE)}`);
        
        const setTx = await kvStore.set(TEST_KEY, TEST_VALUE);
        console.log(`   📤 Transaction sent: ${setTx.hash}`);
        
        const setReceipt = await setTx.wait();
        console.log(`   ✅ Transaction confirmed in block ${setReceipt.blockNumber}`);
        console.log(`   ⛽ Gas used: ${setReceipt.gasUsed.toString()}`);
        
        // Check for events
        const events = setReceipt.events?.filter(e => e.event === 'KeySet') || [];
        if (events.length > 0) {
            console.log(`   🎉 KeySet event emitted: ${events[0].args.key}`);
        }
        
        // Test 3: Check if key exists (should be true now)
        console.log('\n📋 Test 3: Check if key exists (should be true)');
        const existsAfter = await kvStore.exists(TEST_KEY);
        console.log(`   Key exists after set: ${existsAfter}`);
        
        if (!existsAfter) {
            throw new Error('Key should exist after setting');
        }
        
        // Test 4: Get the value back
        console.log('\n📋 Test 4: Get value back');
        const retrievedValue = await kvStore.get(TEST_KEY);
        const retrievedString = ethers.utils.toUtf8String(retrievedValue);
        console.log(`   Retrieved value: ${retrievedString}`);
        
        if (retrievedString !== ethers.utils.toUtf8String(TEST_VALUE)) {
            throw new Error(`Value mismatch. Expected: ${ethers.utils.toUtf8String(TEST_VALUE)}, Got: ${retrievedString}`);
        }
        
        // Test 5: Update the value
        console.log('\n📋 Test 5: Update value');
        const newValue = ethers.utils.toUtf8Bytes("Updated value for SuperNet!");
        const updateTx = await kvStore.set(TEST_KEY, newValue);
        await updateTx.wait();
        console.log('   ✅ Value updated');
        
        const updatedValue = await kvStore.get(TEST_KEY);
        const updatedString = ethers.utils.toUtf8String(updatedValue);
        console.log(`   New value: ${updatedString}`);
        
        // Test 6: Delete the key
        console.log('\n📋 Test 6: Delete key');
        const deleteTx = await kvStore.delete(TEST_KEY);
        await deleteTx.wait();
        console.log('   ✅ Key deleted');
        
        const existsAfterDelete = await kvStore.exists(TEST_KEY);
        console.log(`   Key exists after delete: ${existsAfterDelete}`);
        
        if (existsAfterDelete) {
            throw new Error('Key should not exist after deletion');
        }
        
        console.log('\n🎉 All tests passed! KV Precompile is working correctly.');
        console.log('==========================================');
        
    } catch (error) {
        console.error('\n❌ Test failed:', error.message);
        console.error('==========================================');
        process.exit(1);
    }
}

// Handle unhandled promise rejections
process.on('unhandledRejection', (reason, promise) => {
    console.error('Unhandled Rejection at:', promise, 'reason:', reason);
    process.exit(1);
});

if (require.main === module) {
    main();
}
