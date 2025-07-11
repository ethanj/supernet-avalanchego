// SuperNet I-VM v0.9 Compatibility Tests
//
// This package tests the compatibility of the new I-VM protocol buffer
// definitions with sample KV transactions from T1 Sprint 2.

package tests

import (
	"crypto/sha256"
	"encoding/hex"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/timestamppb"

	ivmv09 "github.com/ethanj/supernet-monorepo/ivm/gen/go/ivm/v0_9"
)

// TestKVTransactionCompatibility tests round-trip encoding/decoding of KV transactions
func TestKVTransactionCompatibility(t *testing.T) {
	tests := []struct {
		name        string
		operation   ivmv09.KVOperationType
		key         []byte
		value       []byte
		namespace   string
		expectError bool
	}{
		{
			name:      "KV Set Operation",
			operation: ivmv09.KVOperationType_KV_OPERATION_TYPE_SET,
			key:       []byte("test-key-1234567890abcdef1234567890abcdef"),
			value:     []byte("Hello, SuperNet KV Store!"),
			namespace: "test",
		},
		{
			name:      "KV Get Operation",
			operation: ivmv09.KVOperationType_KV_OPERATION_TYPE_GET,
			key:       []byte("test-key-1234567890abcdef1234567890abcdef"),
			namespace: "test",
		},
		{
			name:      "KV Delete Operation",
			operation: ivmv09.KVOperationType_KV_OPERATION_TYPE_DELETE,
			key:       []byte("test-key-1234567890abcdef1234567890abcdef"),
			namespace: "test",
		},
		{
			name:      "KV Exists Operation",
			operation: ivmv09.KVOperationType_KV_OPERATION_TYPE_EXISTS,
			key:       []byte("test-key-1234567890abcdef1234567890abcdef"),
			namespace: "test",
		},
		{
			name:      "KV Keys Operation",
			operation: ivmv09.KVOperationType_KV_OPERATION_TYPE_KEYS,
			namespace: "test",
		},
		{
			name:      "Large Value Test",
			operation: ivmv09.KVOperationType_KV_OPERATION_TYPE_SET,
			key:       []byte("large-value-key1234567890abcdef1234567890"),
			value:     make([]byte, 32*1024), // 32KB value (max size from T1 spec)
			namespace: "test",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			// Create a sample KV transaction
			tx := createSampleKVTransaction(tt.operation, tt.key, tt.value, tt.namespace)

			// Test round-trip encoding/decoding
			testRoundTripEncoding(t, tx)

			// Test transaction validation
			testTransactionValidation(t, tx)

			// Test compatibility with T1 KV precompile format
			testT1Compatibility(t, tx)
		})
	}
}

// TestCrossChainTransactionCompatibility tests cross-chain message transactions
func TestCrossChainTransactionCompatibility(t *testing.T) {
	// Create a sample cross-chain transaction
	tx := createSampleCrossChainTransaction()

	// Test round-trip encoding/decoding
	testRoundTripEncoding(t, tx)

	// Test transaction validation
	testTransactionValidation(t, tx)

	// Test cross-chain specific features
	testCrossChainFeatures(t, tx)
}

// TestContractExecutionCompatibility tests smart contract execution transactions
func TestContractExecutionCompatibility(t *testing.T) {
	// Create a sample contract execution transaction
	tx := createSampleContractExecutionTransaction()

	// Test round-trip encoding/decoding
	testRoundTripEncoding(t, tx)

	// Test transaction validation
	testTransactionValidation(t, tx)

	// Test contract execution specific features
	testContractExecutionFeatures(t, tx)
}

// Helper functions

func createSampleKVTransaction(opType ivmv09.KVOperationType, key, value []byte, namespace string) *ivmv09.Transaction {
	now := timestamppb.Now()
	expiresAt := timestamppb.New(time.Now().Add(1 * time.Hour))

	// Ensure key is exactly 32 bytes for compatibility with Ethereum
	if len(key) < 32 {
		paddedKey := make([]byte, 32)
		copy(paddedKey, key)
		key = paddedKey
	} else if len(key) > 32 {
		key = key[:32]
	}

	return &ivmv09.Transaction{
		Header: &ivmv09.TransactionHeader{
			Version:               1,
			TxId:                  generateTxID(),
			SourceChainId:         "supernet-localnet-99999",
			DestinationChainId:    "supernet-localnet-99999",
			Nonce:                 1,
			GasLimit:              21000,
			MaxFeePerGas:          50000000000,  // 50 nAVAX
			MaxPriorityFeePerGas:  25000000000,  // 25 nAVAX
			ExpiresAt:             expiresAt,
			TxType:                ivmv09.TransactionType_TRANSACTION_TYPE_KV_OPERATION,
		},
		Payload: &ivmv09.TransactionPayload{
			Payload: &ivmv09.TransactionPayload_KvOperation{
				KvOperation: &ivmv09.KVOperation{
					OperationType: opType,
					Key:           key,
					Value:         value,
					Namespace:     namespace,
					TtlSeconds:    0, // Permanent storage
				},
			},
		},
		Signature: &ivmv09.Signature{
			Algorithm:     ivmv09.SignatureAlgorithm_SIGNATURE_ALGORITHM_ECDSA_SECP256K1,
			PublicKey:     generatePublicKey(),
			SignatureBytes: generateSignature(),
			RecoveryId:    0,
		},
		Metadata: &ivmv09.TransactionMetadata{
			CreatedAt:     now,
			ClientId:      "supernet-test-client",
			ClientVersion: "v0.9.0",
			Tags:          []string{"test", "kv-operation", "compatibility"},
			CustomFields: map[string]string{
				"test_suite": "compatibility",
				"version":    "v0.9",
			},
		},
	}
}

func createSampleCrossChainTransaction() *ivmv09.Transaction {
	now := timestamppb.Now()
	expiresAt := timestamppb.New(time.Now().Add(1 * time.Hour))

	return &ivmv09.Transaction{
		Header: &ivmv09.TransactionHeader{
			Version:               1,
			TxId:                  generateTxID(),
			SourceChainId:         "supernet-localnet-99999",
			DestinationChainId:    "avalanche-mainnet-43114",
			Nonce:                 2,
			GasLimit:              100000,
			MaxFeePerGas:          100000000000, // 100 nAVAX
			MaxPriorityFeePerGas:  50000000000,  // 50 nAVAX
			ExpiresAt:             expiresAt,
			TxType:                ivmv09.TransactionType_TRANSACTION_TYPE_CROSS_CHAIN_MESSAGE,
		},
		Payload: &ivmv09.TransactionPayload{
			Payload: &ivmv09.TransactionPayload_CrossChainMessage{
				CrossChainMessage: &ivmv09.CrossChainMessage{
					MessageType:   "token_transfer",
					Payload:       []byte(`{"amount":"1000000000000000000","token":"AVAX"}`),
					TargetAddress: generateAddress(),
					Callback: &ivmv09.CallbackInfo{
						CallbackAddress:  generateAddress(),
						CallbackSelector: []byte{0x12, 0x34, 0x56, 0x78},
						CallbackGasLimit: 50000,
					},
					Priority: 1,
				},
			},
		},
		Signature: &ivmv09.Signature{
			Algorithm:     ivmv09.SignatureAlgorithm_SIGNATURE_ALGORITHM_ECDSA_SECP256K1,
			PublicKey:     generatePublicKey(),
			SignatureBytes: generateSignature(),
			RecoveryId:    0,
		},
		Metadata: &ivmv09.TransactionMetadata{
			CreatedAt:     now,
			ClientId:      "supernet-bridge-client",
			ClientVersion: "v0.9.0",
			Tags:          []string{"cross-chain", "bridge", "token-transfer"},
		},
	}
}

func createSampleContractExecutionTransaction() *ivmv09.Transaction {
	now := timestamppb.Now()
	expiresAt := timestamppb.New(time.Now().Add(1 * time.Hour))

	// Sample function call: transfer(address,uint256)
	functionSelector := []byte{0xa9, 0x05, 0x9c, 0xbb} // transfer(address,uint256)
	functionArgs := make([]byte, 64)                    // ABI-encoded arguments

	return &ivmv09.Transaction{
		Header: &ivmv09.TransactionHeader{
			Version:               1,
			TxId:                  generateTxID(),
			SourceChainId:         "supernet-localnet-99999",
			DestinationChainId:    "supernet-localnet-99999",
			Nonce:                 3,
			GasLimit:              200000,
			MaxFeePerGas:          75000000000,  // 75 nAVAX
			MaxPriorityFeePerGas:  25000000000,  // 25 nAVAX
			ExpiresAt:             expiresAt,
			TxType:                ivmv09.TransactionType_TRANSACTION_TYPE_CONTRACT_EXECUTION,
		},
		Payload: &ivmv09.TransactionPayload{
			Payload: &ivmv09.TransactionPayload_ContractExecution{
				ContractExecution: &ivmv09.ContractExecution{
					ContractAddress:  generateAddress(),
					FunctionSelector: functionSelector,
					FunctionArgs:     functionArgs,
					Value:            0,
				},
			},
		},
		Signature: &ivmv09.Signature{
			Algorithm:     ivmv09.SignatureAlgorithm_SIGNATURE_ALGORITHM_ECDSA_SECP256K1,
			PublicKey:     generatePublicKey(),
			SignatureBytes: generateSignature(),
			RecoveryId:    0,
		},
		Metadata: &ivmv09.TransactionMetadata{
			CreatedAt:     now,
			ClientId:      "supernet-dapp-client",
			ClientVersion: "v0.9.0",
			Tags:          []string{"contract", "execution", "erc20"},
		},
	}
}

func testRoundTripEncoding(t *testing.T, tx *ivmv09.Transaction) {
	// Marshal to bytes
	data, err := proto.Marshal(tx)
	require.NoError(t, err, "Failed to marshal transaction")
	require.NotEmpty(t, data, "Marshaled data should not be empty")

	// Unmarshal back to transaction
	var decodedTx ivmv09.Transaction
	err = proto.Unmarshal(data, &decodedTx)
	require.NoError(t, err, "Failed to unmarshal transaction")

	// Verify round-trip integrity
	assert.Equal(t, tx.Header.Version, decodedTx.Header.Version)
	assert.Equal(t, tx.Header.TxId, decodedTx.Header.TxId)
	assert.Equal(t, tx.Header.SourceChainId, decodedTx.Header.SourceChainId)
	assert.Equal(t, tx.Header.TxType, decodedTx.Header.TxType)
	assert.Equal(t, tx.Signature.Algorithm, decodedTx.Signature.Algorithm)

	// Verify payload integrity based on transaction type
	switch tx.Header.TxType {
	case ivmv09.TransactionType_TRANSACTION_TYPE_KV_OPERATION:
		originalKV := tx.Payload.GetKvOperation()
		decodedKV := decodedTx.Payload.GetKvOperation()
		assert.Equal(t, originalKV.OperationType, decodedKV.OperationType)
		assert.Equal(t, originalKV.Key, decodedKV.Key)
		assert.Equal(t, originalKV.Value, decodedKV.Value)
		assert.Equal(t, originalKV.Namespace, decodedKV.Namespace)
	}
}

func testTransactionValidation(t *testing.T, tx *ivmv09.Transaction) {
	// Validate header
	assert.NotNil(t, tx.Header, "Transaction header should not be nil")
	assert.Greater(t, tx.Header.Version, uint32(0), "Version should be greater than 0")
	assert.NotEmpty(t, tx.Header.TxId, "Transaction ID should not be empty")
	assert.NotEmpty(t, tx.Header.SourceChainId, "Source chain ID should not be empty")

	// Validate payload
	assert.NotNil(t, tx.Payload, "Transaction payload should not be nil")

	// Validate signature
	assert.NotNil(t, tx.Signature, "Transaction signature should not be nil")
	assert.NotEqual(t, ivmv09.SignatureAlgorithm_SIGNATURE_ALGORITHM_UNSPECIFIED, tx.Signature.Algorithm)
	assert.NotEmpty(t, tx.Signature.PublicKey, "Public key should not be empty")
	assert.NotEmpty(t, tx.Signature.SignatureBytes, "Signature bytes should not be empty")
}

func testT1Compatibility(t *testing.T, tx *ivmv09.Transaction) {
	// Test compatibility with T1 KV precompile specifications
	if tx.Header.TxType == ivmv09.TransactionType_TRANSACTION_TYPE_KV_OPERATION {
		kvOp := tx.Payload.GetKvOperation()
		assert.NotNil(t, kvOp, "KV operation should not be nil")

		// Validate key format (32 bytes for Ethereum compatibility)
		assert.Len(t, kvOp.Key, 32, "Key should be exactly 32 bytes for Ethereum compatibility")

		// Validate value size limits (32KB max from T1 spec)
		if len(kvOp.Value) > 0 {
			assert.LessOrEqual(t, len(kvOp.Value), 32*1024, "Value should not exceed 32KB limit")
		}

		// Validate operation types match T1 KV precompile
		validOps := []ivmv09.KVOperationType{
			ivmv09.KVOperationType_KV_OPERATION_TYPE_SET,
			ivmv09.KVOperationType_KV_OPERATION_TYPE_GET,
			ivmv09.KVOperationType_KV_OPERATION_TYPE_DELETE,
			ivmv09.KVOperationType_KV_OPERATION_TYPE_EXISTS,
			ivmv09.KVOperationType_KV_OPERATION_TYPE_KEYS,
		}
		assert.Contains(t, validOps, kvOp.OperationType, "Operation type should be valid")
	}
}

func testCrossChainFeatures(t *testing.T, tx *ivmv09.Transaction) {
	crossChainMsg := tx.Payload.GetCrossChainMessage()
	assert.NotNil(t, crossChainMsg, "Cross-chain message should not be nil")
	assert.NotEmpty(t, crossChainMsg.MessageType, "Message type should not be empty")
	assert.NotEmpty(t, crossChainMsg.Payload, "Message payload should not be empty")
	assert.NotEmpty(t, crossChainMsg.TargetAddress, "Target address should not be empty")
}

func testContractExecutionFeatures(t *testing.T, tx *ivmv09.Transaction) {
	contractExec := tx.Payload.GetContractExecution()
	assert.NotNil(t, contractExec, "Contract execution should not be nil")
	assert.NotEmpty(t, contractExec.ContractAddress, "Contract address should not be empty")
	assert.Len(t, contractExec.FunctionSelector, 4, "Function selector should be 4 bytes")
}

// Utility functions for generating test data

func generateTxID() []byte {
	hash := sha256.Sum256([]byte("test-transaction-id"))
	return hash[:]
}

func generatePublicKey() []byte {
	// Generate a sample 33-byte compressed public key
	pubKey := make([]byte, 33)
	pubKey[0] = 0x02 // Compressed public key prefix
	copy(pubKey[1:], []byte("test-public-key-1234567890abcdef"))
	return pubKey
}

func generateSignature() []byte {
	// Generate a sample 64-byte ECDSA signature
	sig := make([]byte, 64)
	copy(sig, []byte("test-signature-r-component-32-bytes-"))
	copy(sig[32:], []byte("test-signature-s-component-32-bytes-"))
	return sig
}

func generateAddress() []byte {
	// Generate a sample 20-byte Ethereum address
	addr := make([]byte, 20)
	copy(addr, []byte("test-address-20-byte"))
	return addr
}

// Benchmark tests for performance validation

func BenchmarkTransactionEncoding(b *testing.B) {
	tx := createSampleKVTransaction(
		ivmv09.KVOperationType_KV_OPERATION_TYPE_SET,
		[]byte("benchmark-key-1234567890abcdef1234567890abcdef"),
		[]byte("benchmark value for performance testing"),
		"benchmark",
	)

	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		data, err := proto.Marshal(tx)
		if err != nil {
			b.Fatal(err)
		}
		_ = data
	}
}

func BenchmarkTransactionDecoding(b *testing.B) {
	tx := createSampleKVTransaction(
		ivmv09.KVOperationType_KV_OPERATION_TYPE_SET,
		[]byte("benchmark-key-1234567890abcdef1234567890abcdef"),
		[]byte("benchmark value for performance testing"),
		"benchmark",
	)

	data, err := proto.Marshal(tx)
	if err != nil {
		b.Fatal(err)
	}

	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		var decodedTx ivmv09.Transaction
		err := proto.Unmarshal(data, &decodedTx)
		if err != nil {
			b.Fatal(err)
		}
	}
}
