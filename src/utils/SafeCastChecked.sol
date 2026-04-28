// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       SafeCastChecked
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Checked numeric downcasts that revert with a custom error instead
///              of silently truncating.
/// @dev         Solidity 0.8.x does not insert automatic checks for explicit casts
///              (`uint128(x)` will truncate, not revert, even when x > type(uint128).max).
///              This library provides explicit helpers for the common cases.
///              All helpers are pure, no SLOAD/SSTORE, and inline-friendly.
/// @custom:class       *
/// @custom:swc         SWC-101
/// @custom:stride      Tampering
/// @custom:invariant   for every helper f: f(x) reverts iff x is outside the target type's range
/// @custom:limitation  utility module; not a standalone defensive primitive
/// @custom:gas         ~120 gas per cast (one comparison, no storage)
/// @custom:license     MIT
/// @custom:version     1.0.0
library SafeCastChecked {
    error Overflow();
    error Underflow();

    // ---------------- unsigned downcasts ----------------

    function toUint240(uint256 x) internal pure returns (uint240) {
        if (x > type(uint240).max) revert Overflow();
        return uint240(x);
    }

    function toUint224(uint256 x) internal pure returns (uint224) {
        if (x > type(uint224).max) revert Overflow();
        return uint224(x);
    }

    function toUint208(uint256 x) internal pure returns (uint208) {
        if (x > type(uint208).max) revert Overflow();
        return uint208(x);
    }

    function toUint192(uint256 x) internal pure returns (uint192) {
        if (x > type(uint192).max) revert Overflow();
        return uint192(x);
    }

    function toUint176(uint256 x) internal pure returns (uint176) {
        if (x > type(uint176).max) revert Overflow();
        return uint176(x);
    }

    function toUint160(uint256 x) internal pure returns (uint160) {
        if (x > type(uint160).max) revert Overflow();
        return uint160(x);
    }

    function toUint128(uint256 x) internal pure returns (uint128) {
        if (x > type(uint128).max) revert Overflow();
        return uint128(x);
    }

    function toUint96(uint256 x) internal pure returns (uint96) {
        if (x > type(uint96).max) revert Overflow();
        return uint96(x);
    }

    function toUint64(uint256 x) internal pure returns (uint64) {
        if (x > type(uint64).max) revert Overflow();
        return uint64(x);
    }

    function toUint48(uint256 x) internal pure returns (uint48) {
        if (x > type(uint48).max) revert Overflow();
        return uint48(x);
    }

    function toUint40(uint256 x) internal pure returns (uint40) {
        if (x > type(uint40).max) revert Overflow();
        return uint40(x);
    }

    function toUint32(uint256 x) internal pure returns (uint32) {
        if (x > type(uint32).max) revert Overflow();
        return uint32(x);
    }

    function toUint24(uint256 x) internal pure returns (uint24) {
        if (x > type(uint24).max) revert Overflow();
        return uint24(x);
    }

    function toUint16(uint256 x) internal pure returns (uint16) {
        if (x > type(uint16).max) revert Overflow();
        return uint16(x);
    }

    function toUint8(uint256 x) internal pure returns (uint8) {
        if (x > type(uint8).max) revert Overflow();
        return uint8(x);
    }

    // ---------------- signed downcasts ----------------

    function toInt248(int256 x) internal pure returns (int248) {
        if (x < type(int248).min) revert Underflow();
        if (x > type(int248).max) revert Overflow();
        return int248(x);
    }

    function toInt224(int256 x) internal pure returns (int224) {
        if (x < type(int224).min) revert Underflow();
        if (x > type(int224).max) revert Overflow();
        return int224(x);
    }

    function toInt128(int256 x) internal pure returns (int128) {
        if (x < type(int128).min) revert Underflow();
        if (x > type(int128).max) revert Overflow();
        return int128(x);
    }

    function toInt96(int256 x) internal pure returns (int96) {
        if (x < type(int96).min) revert Underflow();
        if (x > type(int96).max) revert Overflow();
        return int96(x);
    }

    function toInt64(int256 x) internal pure returns (int64) {
        if (x < type(int64).min) revert Underflow();
        if (x > type(int64).max) revert Overflow();
        return int64(x);
    }

    function toInt32(int256 x) internal pure returns (int32) {
        if (x < type(int32).min) revert Underflow();
        if (x > type(int32).max) revert Overflow();
        return int32(x);
    }

    function toInt16(int256 x) internal pure returns (int16) {
        if (x < type(int16).min) revert Underflow();
        if (x > type(int16).max) revert Overflow();
        return int16(x);
    }

    function toInt8(int256 x) internal pure returns (int8) {
        if (x < type(int8).min) revert Underflow();
        if (x > type(int8).max) revert Overflow();
        return int8(x);
    }

    // ---------------- cross-sign conversions ----------------

    /// @notice uint256 → int256 (overflow iff x > uint256(type(int256).max)).
    function toInt256(uint256 x) internal pure returns (int256) {
        if (x > uint256(type(int256).max)) revert Overflow();
        return int256(x);
    }

    /// @notice int256 → uint256 (reverts on negative).
    function toUint256(int256 x) internal pure returns (uint256) {
        if (x < 0) revert Underflow();
        return uint256(x);
    }
}
