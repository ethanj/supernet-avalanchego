// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../../contracts/KeyValueManager.sol";

contract KeyValueManagerTest is Test {
    KeyValueManager public keyValueManager;
    
    address public admin = address(0x1);
    address public writer = address(0x2);
    address public reader = address(0x3);
    address public unauthorized = address(0x4);
    
    bytes32 public constant TEST_KEY = keccak256("test-key");
    bytes public constant TEST_VALUE = "test-value";
    
    event KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed caller);
    event KeyDeleted(bytes32 indexed key, address indexed caller);
    event BatchOperation(address indexed caller, uint256 operationCount);
    
    function setUp() public {
        // Deploy contract with admin
        vm.prank(admin);
        keyValueManager = new KeyValueManager(admin);
        
        // Grant roles
        vm.startPrank(admin);
        keyValueManager.grantRole(keyValueManager.WRITER_ROLE(), writer);
        keyValueManager.grantRole(keyValueManager.READER_ROLE(), reader);
        vm.stopPrank();
    }
    
    function testDeployment() public {
        assertEq(keyValueManager.version(), "1.0.0");
        assertTrue(keyValueManager.hasRole(keyValueManager.ADMIN_ROLE(), admin));
        assertTrue(keyValueManager.hasRole(keyValueManager.WRITER_ROLE(), admin));
        assertTrue(keyValueManager.hasRole(keyValueManager.READER_ROLE(), admin));
    }
    
    function testSetKeyValue() public {
        vm.prank(writer);
        
        vm.expectEmit(true, true, true, true);
        emit KeySet(TEST_KEY, keccak256(TEST_VALUE), writer);
        
        keyValueManager.set(TEST_KEY, TEST_VALUE);
    }
    
    function testSetUnauthorized() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        keyValueManager.set(TEST_KEY, TEST_VALUE);
    }
    
    function testSetInvalidKey() public {
        vm.prank(writer);
        vm.expectRevert(KeyValueManager.InvalidKey.selector);
        keyValueManager.set(bytes32(0), TEST_VALUE);
    }
    
    function testSetValueTooLarge() public {
        bytes memory largeValue = new bytes(33 * 1024); // 33KB
        
        vm.prank(writer);
        vm.expectRevert(KeyValueManager.ValueTooLarge.selector);
        keyValueManager.set(TEST_KEY, largeValue);
    }
    
    function testGetKeyValue() public {
        // First set a value
        vm.prank(writer);
        keyValueManager.set(TEST_KEY, TEST_VALUE);
        
        // Then get it
        vm.prank(reader);
        bytes memory result = keyValueManager.get(TEST_KEY);
        assertEq(result, TEST_VALUE);
    }
    
    function testGetUnauthorized() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        keyValueManager.get(TEST_KEY);
    }
    
    function testExists() public {
        // Key should not exist initially
        vm.prank(reader);
        assertFalse(keyValueManager.exists(TEST_KEY));
        
        // Set the key
        vm.prank(writer);
        keyValueManager.set(TEST_KEY, TEST_VALUE);
        
        // Key should exist now
        vm.prank(reader);
        assertTrue(keyValueManager.exists(TEST_KEY));
    }
    
    function testDeleteKey() public {
        // Set a key first
        vm.prank(writer);
        keyValueManager.set(TEST_KEY, TEST_VALUE);
        
        // Verify it exists
        vm.prank(reader);
        assertTrue(keyValueManager.exists(TEST_KEY));
        
        // Delete it
        vm.prank(writer);
        vm.expectEmit(true, true, true, true);
        emit KeyDeleted(TEST_KEY, writer);
        keyValueManager.deleteKey(TEST_KEY);
        
        // Verify it no longer exists
        vm.prank(reader);
        assertFalse(keyValueManager.exists(TEST_KEY));
    }
    
    function testDeleteNonExistentKey() public {
        vm.prank(writer);
        vm.expectRevert(KeyValueManager.KeyNotFound.selector);
        keyValueManager.deleteKey(TEST_KEY);
    }
    
    function testBatchSet() public {
        KeyValueManager.KeyValuePair[] memory pairs = new KeyValueManager.KeyValuePair[](3);
        pairs[0] = KeyValueManager.KeyValuePair(keccak256("key1"), "value1");
        pairs[1] = KeyValueManager.KeyValuePair(keccak256("key2"), "value2");
        pairs[2] = KeyValueManager.KeyValuePair(keccak256("key3"), "value3");
        
        vm.prank(writer);
        vm.expectEmit(true, true, true, true);
        emit BatchOperation(writer, 3);
        
        KeyValueManager.BatchResult[] memory results = keyValueManager.batchSet(pairs);
        
        assertEq(results.length, 3);
        for (uint i = 0; i < results.length; i++) {
            assertTrue(results[i].success);
        }
    }
    
    function testBatchSetInvalidSize() public {
        KeyValueManager.KeyValuePair[] memory emptyPairs = new KeyValueManager.KeyValuePair[](0);
        
        vm.prank(writer);
        vm.expectRevert(KeyValueManager.InvalidBatchSize.selector);
        keyValueManager.batchSet(emptyPairs);
    }
    
    function testPauseUnpause() public {
        // Initially not paused
        assertFalse(keyValueManager.paused());
        
        // Pause
        vm.prank(admin);
        keyValueManager.pause();
        assertTrue(keyValueManager.paused());
        
        // Try to set while paused (should fail)
        vm.prank(writer);
        vm.expectRevert();
        keyValueManager.set(TEST_KEY, TEST_VALUE);
        
        // Unpause
        vm.prank(admin);
        keyValueManager.unpause();
        assertFalse(keyValueManager.paused());
        
        // Should work again
        vm.prank(writer);
        keyValueManager.set(TEST_KEY, TEST_VALUE);
    }
    
    function testRoleManagement() public {
        address newUser = address(0x5);
        bytes32 writerRole = keyValueManager.WRITER_ROLE();
        
        // Initially should not have role
        assertFalse(keyValueManager.hasRole(writerRole, newUser));
        
        // Grant role
        vm.prank(admin);
        keyValueManager.grantRole(writerRole, newUser);
        assertTrue(keyValueManager.hasRole(writerRole, newUser));
        
        // Revoke role
        vm.prank(admin);
        keyValueManager.revokeRole(writerRole, newUser);
        assertFalse(keyValueManager.hasRole(writerRole, newUser));
    }
    
    function testUnauthorizedRoleManagement() public {
        bytes32 writerRole = keyValueManager.WRITER_ROLE();
        
        vm.prank(unauthorized);
        vm.expectRevert();
        keyValueManager.grantRole(writerRole, unauthorized);
    }
    
    // Fuzz testing
    function testFuzzSetGet(bytes32 key, bytes calldata value) public {
        vm.assume(key != bytes32(0));
        vm.assume(value.length <= 32 * 1024);
        
        vm.prank(writer);
        keyValueManager.set(key, value);
        
        vm.prank(reader);
        bytes memory result = keyValueManager.get(key);
        assertEq(result, value);
    }
    
    function testFuzzExists(bytes32 key) public {
        vm.assume(key != bytes32(0));
        
        // Should not exist initially
        vm.prank(reader);
        assertFalse(keyValueManager.exists(key));
        
        // Set and check
        vm.prank(writer);
        keyValueManager.set(key, "test");
        
        vm.prank(reader);
        assertTrue(keyValueManager.exists(key));
    }
    
    // Gas optimization tests
    function testGasUsage() public {
        vm.prank(writer);
        
        uint256 gasBefore = gasleft();
        keyValueManager.set(TEST_KEY, TEST_VALUE);
        uint256 gasUsed = gasBefore - gasleft();
        
        console.log("Gas used for set operation:", gasUsed);
        
        // Gas usage should be reasonable
        assertLt(gasUsed, 200000);
    }
    
    function testBatchGasEfficiency() public {
        KeyValueManager.KeyValuePair[] memory pairs = new KeyValueManager.KeyValuePair[](10);
        for (uint i = 0; i < 10; i++) {
            pairs[i] = KeyValueManager.KeyValuePair(
                keccak256(abi.encodePacked("key", i)),
                abi.encodePacked("value", i)
            );
        }
        
        vm.prank(writer);
        uint256 gasBefore = gasleft();
        keyValueManager.batchSet(pairs);
        uint256 gasUsed = gasBefore - gasleft();
        
        console.log("Gas used for batch set (10 items):", gasUsed);
        console.log("Gas per item:", gasUsed / 10);
    }
}
