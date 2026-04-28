// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Bytes32Utils} from "smc-templates/utils/Bytes32Utils.sol";

/// @notice Demonstrates picking a namespaced storage slot for a custom guard,
///         the same pattern used internally by ReentrancyGuardTransient.
contract ExampleNamespacedFlag {
    bytes32 private constant _SLOT = keccak256("smc.templates.example.namespaced.flag");

    function set() external {
        bytes32 slot = _SLOT;
        assembly ("memory-safe") {
            sstore(slot, 1)
        }
    }

    function get() external view returns (bool) {
        bytes32 slot = _SLOT;
        uint256 v;
        assembly ("memory-safe") {
            v := sload(slot)
        }
        return v != 0;
    }

    /// @notice Round-trip helper as a sanity check.
    function pack(address a) external pure returns (bytes32) {
        return Bytes32Utils.fromAddress(a);
    }

    function unpack(bytes32 b) external pure returns (address) {
        return Bytes32Utils.toAddress(b);
    }
}
