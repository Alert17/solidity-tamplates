// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       FlashLoanGuard
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Intra-transaction invariant guard to defuse flash-loan-assisted
///              exploits. Records a snapshot at entry, re-checks it at exit.
/// @dev         Typical use: guard the entry points of a protocol that is
///              sensitive to balance spikes (single-tx borrow + exploit + repay).
///              Integrator provides `_invariantSnapshot()` and `_checkInvariant(snap)`.
/// @custom:class       C
/// @custom:swc         SWC-107
/// @custom:stride      Tampering (economic contour)
/// @custom:invariant   _checkInvariant(snapshot) holds at the end of every guarded call
/// @custom:limitation  Cancun-only (uses transient storage); single-entry per tx
/// @custom:gas         ~1_500 gas overhead per guarded call (TLOAD+TSTORE pair)
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract FlashLoanGuard {
    error InvariantBroken();
    error AlreadyInside();

    bytes32 private constant _SLOT =
        keccak256("smc.templates.flashloan.guard.snapshot");

    modifier guarded() {
        _enter();
        _;
        _exit();
    }

    function _enter() private {
        bytes32 slot = _SLOT;
        bytes32 prev;
        assembly ("memory-safe") { prev := tload(slot) }
        if (prev != 0) revert AlreadyInside();
        bytes32 snap = _invariantSnapshot();
        assembly ("memory-safe") { tstore(slot, snap) }
    }

    function _exit() private {
        bytes32 slot = _SLOT;
        bytes32 snap;
        assembly ("memory-safe") { snap := tload(slot) }
        if (!_checkInvariant(snap)) revert InvariantBroken();
        assembly ("memory-safe") { tstore(slot, 0) }
    }

    /// @notice Integrator hook: produce a 32-byte summary of the state that
    ///         must be preserved across the call.
    function _invariantSnapshot() internal view virtual returns (bytes32);

    /// @notice Integrator hook: verify that the post-call state is consistent
    ///         with the snapshot. Return false to revert the enclosing call.
    function _checkInvariant(bytes32 snapshot) internal view virtual returns (bool);
}
