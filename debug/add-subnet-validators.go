// Copyright (C) 2019-2024, Ava Labs, Inc. All rights reserved.
// See the file LICENSE for licensing terms.

package main

import (
	"context"
	"log"
	"time"

	"github.com/ava-labs/avalanchego/genesis"
	"github.com/ava-labs/avalanchego/ids"
	"github.com/ava-labs/avalanchego/utils/units"
	"github.com/ava-labs/avalanchego/vms/platformvm/txs"
	"github.com/ava-labs/avalanchego/vms/secp256k1fx"
	"github.com/ava-labs/avalanchego/wallet/subnet/primary"
)

func main() {
	key := genesis.EWOQKey
	uri := primary.LocalAPIURI
	kc := secp256k1fx.NewKeychain(key)

	// Our subnet ID from the investigation
	subnetIDStr := "2W9boARgCWL25z6pMFNtkCfNA5v28VGg9PmBgUJfuKndEdhrvw"

	// Node IDs from the network status
	nodeIDs := []string{
		"NodeID-7Xhw2mDxuDS44j42TCB6U5579esbSt3Lg",
		"NodeID-MFrZFVCXPv5iCn6M9K6XduxGTYp891xXZ",
	}

	startTime := time.Now().Add(time.Minute)
	duration := 2 * 7 * 24 * time.Hour // 2 weeks
	weight := units.Schmeckle

	subnetID, err := ids.FromString(subnetIDStr)
	if err != nil {
		log.Fatalf("failed to parse subnet ID: %s\n", err)
	}

	ctx := context.Background()

	// MakePWallet fetches the available UTXOs owned by [kc] on the P-chain that
	// [uri] is hosting and registers [subnetID].
	walletSyncStartTime := time.Now()
	wallet, err := primary.MakePWallet(
		ctx,
		uri,
		kc,
		primary.WalletConfig{
			SubnetIDs: []ids.ID{subnetID},
		},
	)
	if err != nil {
		log.Fatalf("failed to initialize wallet: %s\n", err)
	}
	log.Printf("synced wallet in %s\n", time.Since(walletSyncStartTime))

	// Add each node as a validator
	for _, nodeIDStr := range nodeIDs {
		nodeID, err := ids.NodeIDFromString(nodeIDStr)
		if err != nil {
			log.Fatalf("failed to parse node ID %s: %s\n", nodeIDStr, err)
		}

		log.Printf("Adding validator %s to subnet %s\n", nodeID, subnetID)

		addValidatorStartTime := time.Now()
		addValidatorTx, err := wallet.IssueAddSubnetValidatorTx(&txs.SubnetValidator{
			Validator: txs.Validator{
				NodeID: nodeID,
				Start:  uint64(startTime.Unix()),
				End:    uint64(startTime.Add(duration).Unix()),
				Wght:   weight,
			},
			Subnet: subnetID,
		})
		if err != nil {
			log.Fatalf("failed to issue add subnet validator transaction for %s: %s\n", nodeID, err)
		}
		log.Printf("added new subnet validator %s to %s with %s in %s\n", nodeID, subnetID, addValidatorTx.ID(), time.Since(addValidatorStartTime))

		// Wait a bit between transactions
		time.Sleep(2 * time.Second)
	}

	log.Println("Successfully added all validators to subnet!")
}
