// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       ReentrancyGuardTransient
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Reentrancy protection using EIP-1153 transient storage.
/// @dev         Gas cost per guarded call is ~100 (TSTORE + TLOAD) vs. ~5000 for
///              the classical SSTORE/SLOAD approach. Requires `cancun` EVM or later.
///
///              Namespaced slot: keccak256("smc.templates.reentrancy.transient").
///              Using a namespaced slot instead of storage slot 0 avoids collisions
///              if an inheriting contract is later upgraded via a proxy, or if it
///              uses transient storage for other purposes.
///
///              Inherit this contract and add the `nonReentrant` modifier to any
///              external/public function that (a) is callable by untrusted code and
///              (b) performs external calls which might re-enter.
/// @custom:class       A
/// @custom:swc         SWC-107
/// @custom:stride      Tampering
/// @custom:invariant   _GUARD_SLOT == 1 during guarded call, 0 otherwise
/// @custom:limitation  Requires Solidity >=0.8.24 and EVM >=cancun (EIP-1153)
/// @custom:gas         ~100 gas per nonReentrant entry
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract ReentrancyGuardTransient {
    /// @dev Computed at compile time; folded to a single PUSH32 in bytecode.
    bytes32 private constant _GUARD_SLOT =
        keccak256("smc.templates.reentrancy.transient");

    error ReentrantCall();

    modifier nonReentrant() {
        _reentrancyGuardEnter();
        _;
        _reentrancyGuardLeave();
    }

    function _reentrancyGuardEnter() private {
        bytes32 slot = _GUARD_SLOT;
        uint256 locked;
        assembly ("memory-safe") {
            locked := tload(slot)
        }
        if (locked != 0) revert ReentrantCall();
        assembly ("memory-safe") {
            tstore(slot, 1)
        }
    }

    function _reentrancyGuardLeave() private {
        bytes32 slot = _GUARD_SLOT;
        assembly ("memory-safe") {
            tstore(slot, 0)
        }
    }

    /// @notice Read-only accessor for tests and downstream integrations.
    function _isReentrantGuarded() internal view returns (bool guarded) {
        bytes32 slot = _GUARD_SLOT;
        uint256 locked;
        assembly ("memory-safe") {
            locked := tload(slot)
        }
        guarded = locked != 0;
    }
}
