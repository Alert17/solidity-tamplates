// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       Bytes32Utils
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Slot-oriented helpers around `bytes32`: namespaced storage
///              slots, address↔bytes32 packing, comparison.
/// @dev         Used internally by templates that pick custom storage slots
///              (ReentrancyGuardTransient, FlashLoanGuard) and by integrators
///              who keep their own namespaced slots.
/// @custom:class       *
/// @custom:swc         SWC-101
/// @custom:stride      Tampering
/// @custom:invariant   namespacedSlot(ns) is collision-free for distinct namespaces
/// @custom:limitation  utility module; not a standalone defensive primitive
/// @custom:gas         pure helpers; no storage access
/// @custom:license     MIT
/// @custom:version     1.0.0
library Bytes32Utils {
    /// @notice Derive a deterministic, collision-resistant storage slot for
    ///         the given namespace string.
    function namespacedSlot(string memory namespace) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("smc.templates.", namespace));
    }

    /// @notice address → bytes32 (right-aligned, the usual EVM convention).
    function fromAddress(address a) internal pure returns (bytes32) {
        return bytes32(uint256(uint160(a)));
    }

    /// @notice bytes32 → address (truncates to the low 160 bits).
    function toAddress(bytes32 b) internal pure returns (address) {
        return address(uint160(uint256(b)));
    }

    /// @notice Constant-time equality. Solidity's `==` on `bytes32` already
    ///         compiles to a constant-time comparison; this is exposed for
    ///         self-documentation in security-sensitive code paths.
    function eq(bytes32 a, bytes32 b) internal pure returns (bool) {
        return a == b;
    }

    /// @notice True iff `b` is the zero word.
    function isZero(bytes32 b) internal pure returns (bool) {
        return b == bytes32(0);
    }
}
