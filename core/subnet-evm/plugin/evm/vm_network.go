// (c) 2019-2020, Ava Labs, Inc. All rights reserved.
// See the file LICENSE for licensing terms.

package evm

import (
	"context"
	"fmt"

	"github.com/ava-labs/avalanchego/ids"
	"github.com/ava-labs/avalanchego/version"
)

// Connected is called when a new peer connects to the VM
func (vm *VM) Connected(ctx context.Context, nodeID ids.NodeID, version *version.Application) error {
	vm.vmLock.Lock()
	defer vm.vmLock.Unlock()

	if err := vm.validatorsManager.Connect(nodeID); err != nil {
		return fmt.Errorf("uptime manager failed to connect node %s: %w", nodeID, err)
	}
	return vm.Network.Connected(ctx, nodeID, version)
}

// Disconnected is called when a peer disconnects from the VM
func (vm *VM) Disconnected(ctx context.Context, nodeID ids.NodeID) error {
	vm.vmLock.Lock()
	defer vm.vmLock.Unlock()

	if err := vm.validatorsManager.Disconnect(nodeID); err != nil {
		return fmt.Errorf("uptime manager failed to disconnect node %s: %w", nodeID, err)
	}

	return vm.Network.Disconnected(ctx, nodeID)
}
