// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       TimestampUtils
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Helpers to reason about `block.timestamp` deadlines and
///              monotonic intervals without overflow surprises.
/// @dev         Used internally by templates that gate actions on time
///              (OwnableTwoStep timelock, EscapeHatch deadman, PullPayment
///              recovery delay).
/// @custom:class       *
/// @custom:swc         SWC-116
/// @custom:stride      Tampering, Denial of Service
/// @custom:invariant   isExpired(d) iff block.timestamp > d; remaining never wraps below zero
/// @custom:limitation  utility module; not a standalone defensive primitive
/// @custom:gas         pure helpers; no storage access
/// @custom:license     MIT
/// @custom:version     1.0.0
library TimestampUtils {
    error Overflow();

    /// @notice True iff `block.timestamp > deadline`.
    function isExpired(uint256 d) internal view returns (bool) {
        return block.timestamp > d;
    }

    /// @notice True iff `block.timestamp >= readyAt`.
    function isReady(uint256 readyAt) internal view returns (bool) {
        return block.timestamp >= readyAt;
    }

    /// @notice Saturating subtraction: `deadline - block.timestamp`, never below 0.
    function remaining(uint256 d) internal view returns (uint256) {
        unchecked {
            return d > block.timestamp ? d - block.timestamp : 0;
        }
    }

    /// @notice Saturating subtraction: `block.timestamp - since`, never below 0.
    function elapsed(uint256 since) internal view returns (uint256) {
        unchecked {
            return block.timestamp > since ? block.timestamp - since : 0;
        }
    }

    /// @notice `block.timestamp + offset`, reverting on overflow.
    function deadline(uint256 offset) internal view returns (uint256) {
        unchecked {
            uint256 d = block.timestamp + offset;
            if (d < block.timestamp) revert Overflow();
            return d;
        }
    }
}
