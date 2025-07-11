// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title KeyValueManager
 * @dev Smart contract wrapper for the KV precompile with access control and advanced features
 * @notice This contract provides a secure interface to the native KV precompile at address 0x0300000000000000000000000000000000000001
 */
contract KeyValueManager is AccessControl, Pausable, ReentrancyGuard {
    /// @dev KV Precompile address
    address private constant KV_PRECOMPILE = 0x0300000000000000000000000000000000000001;
    
    /// @dev Role definitions
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant WRITER_ROLE = keccak256("WRITER_ROLE");
    bytes32 public constant READER_ROLE = keccak256("READER_ROLE");
    
    /// @dev Maximum value size (32KB)
    uint256 public constant MAX_VALUE_SIZE = 32 * 1024;
    
    /// @dev Events
    event KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed caller);
    event KeyDeleted(bytes32 indexed key, address indexed caller);
    event BatchOperation(address indexed caller, uint256 operationCount);
    event AccessGranted(address indexed account, bytes32 indexed role);
    event AccessRevoked(address indexed account, bytes32 indexed role);
    
    /// @dev Custom errors
    error InvalidKey();
    error ValueTooLarge();
    error KeyNotFound();
    error UnauthorizedAccess();
    error PrecompileCallFailed();
    error InvalidBatchSize();
    
    /// @dev Structs for batch operations
    struct KeyValuePair {
        bytes32 key;
        bytes value;
    }
    
    struct BatchResult {
        bool success;
        bytes32 key;
        string error;
    }
    
    /**
     * @dev Constructor sets up roles and initial admin
     * @param admin Address to be granted admin role
     */
    constructor(address admin) {
        if (admin == address(0)) revert UnauthorizedAccess();
        
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(ADMIN_ROLE, admin);
        _grantRole(WRITER_ROLE, admin);
        _grantRole(READER_ROLE, admin);
        
        emit AccessGranted(admin, ADMIN_ROLE);
    }
    
    /**
     * @dev Set a key-value pair in the precompile
     * @param key The key to set (32 bytes)
     * @param value The value to store
     */
    function set(bytes32 key, bytes calldata value) 
        external 
        onlyRole(WRITER_ROLE) 
        whenNotPaused 
        nonReentrant 
    {
        if (key == bytes32(0)) revert InvalidKey();
        if (value.length > MAX_VALUE_SIZE) revert ValueTooLarge();
        
        // Call precompile set function
        (bool success, ) = KV_PRECOMPILE.call(
            abi.encodeWithSignature("set(bytes32,bytes)", key, value)
        );
        
        if (!success) revert PrecompileCallFailed();
        
        bytes32 valueHash = keccak256(value);
        emit KeySet(key, valueHash, msg.sender);
    }
    
    /**
     * @dev Get a value by key from the precompile
     * @param key The key to retrieve
     * @return value The stored value
     */
    function get(bytes32 key) 
        external 
        view 
        onlyRole(READER_ROLE) 
        returns (bytes memory value) 
    {
        if (key == bytes32(0)) revert InvalidKey();
        
        // Call precompile get function
        (bool success, bytes memory result) = KV_PRECOMPILE.staticcall(
            abi.encodeWithSignature("get(bytes32)", key)
        );
        
        if (!success) revert PrecompileCallFailed();
        
        // Decode the result
        value = abi.decode(result, (bytes));
    }
    
    /**
     * @dev Check if a key exists in the precompile
     * @param key The key to check
     * @return exists True if the key exists
     */
    function exists(bytes32 key) 
        external 
        view 
        onlyRole(READER_ROLE) 
        returns (bool exists) 
    {
        if (key == bytes32(0)) revert InvalidKey();
        
        // Call precompile exists function
        (bool success, bytes memory result) = KV_PRECOMPILE.staticcall(
            abi.encodeWithSignature("exists(bytes32)", key)
        );
        
        if (!success) revert PrecompileCallFailed();
        
        exists = abi.decode(result, (bool));
    }
    
    /**
     * @dev Delete a key from the precompile
     * @param key The key to delete
     */
    function deleteKey(bytes32 key) 
        external 
        onlyRole(WRITER_ROLE) 
        whenNotPaused 
        nonReentrant 
    {
        if (key == bytes32(0)) revert InvalidKey();
        
        // Check if key exists first
        if (!this.exists(key)) revert KeyNotFound();
        
        // Call precompile delete function
        (bool success, ) = KV_PRECOMPILE.call(
            abi.encodeWithSignature("delete(bytes32)", key)
        );
        
        if (!success) revert PrecompileCallFailed();
        
        emit KeyDeleted(key, msg.sender);
    }
    
    /**
     * @dev Get all keys from the precompile
     * @return keys Array of all keys
     */
    function getAllKeys() 
        external 
        view 
        onlyRole(READER_ROLE) 
        returns (bytes32[] memory keys) 
    {
        // Call precompile keys function
        (bool success, bytes memory result) = KV_PRECOMPILE.staticcall(
            abi.encodeWithSignature("keys()")
        );
        
        if (!success) revert PrecompileCallFailed();
        
        keys = abi.decode(result, (bytes32[]));
    }
    
    /**
     * @dev Batch set multiple key-value pairs
     * @param pairs Array of key-value pairs to set
     * @return results Array of batch operation results
     */
    function batchSet(KeyValuePair[] calldata pairs) 
        external 
        onlyRole(WRITER_ROLE) 
        whenNotPaused 
        nonReentrant 
        returns (BatchResult[] memory results) 
    {
        if (pairs.length == 0 || pairs.length > 100) revert InvalidBatchSize();
        
        results = new BatchResult[](pairs.length);
        
        for (uint256 i = 0; i < pairs.length; i++) {
            try this.set(pairs[i].key, pairs[i].value) {
                results[i] = BatchResult({
                    success: true,
                    key: pairs[i].key,
                    error: ""
                });
            } catch Error(string memory reason) {
                results[i] = BatchResult({
                    success: false,
                    key: pairs[i].key,
                    error: reason
                });
            } catch {
                results[i] = BatchResult({
                    success: false,
                    key: pairs[i].key,
                    error: "Unknown error"
                });
            }
        }
        
        emit BatchOperation(msg.sender, pairs.length);
    }
    
    /**
     * @dev Grant a role to an account
     * @param role The role to grant
     * @param account The account to grant the role to
     */
    function grantRole(bytes32 role, address account) 
        public 
        override 
        onlyRole(ADMIN_ROLE) 
    {
        super.grantRole(role, account);
        emit AccessGranted(account, role);
    }
    
    /**
     * @dev Revoke a role from an account
     * @param role The role to revoke
     * @param account The account to revoke the role from
     */
    function revokeRole(bytes32 role, address account) 
        public 
        override 
        onlyRole(ADMIN_ROLE) 
    {
        super.revokeRole(role, account);
        emit AccessRevoked(account, role);
    }
    
    /**
     * @dev Pause the contract (admin only)
     */
    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }
    
    /**
     * @dev Unpause the contract (admin only)
     */
    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }
    
    /**
     * @dev Get contract version
     * @return version The contract version
     */
    function version() external pure returns (string memory) {
        return "1.0.0";
    }
}
