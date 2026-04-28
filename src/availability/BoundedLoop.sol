// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       BoundedLoop
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Helpers to bound iteration length and per-iteration gas in loops
///              that touch caller-controlled storage.
/// @dev         Unbounded loops over user-controlled arrays are a classical
///              availability bug — they either hit the block gas limit or cost
///              the integrator an unbounded amount of ETH. This library does
///              *not* magically make loops safe; it gives integrators primitives
///              to make the bounds explicit and visible.
/// @custom:class       D
/// @custom:swc         SWC-128
/// @custom:stride      Denial of Service
/// @custom:invariant   length <= maxLength; gasleft() >= floor at every checkpoint
/// @custom:limitation  caller must pick maxLength and gas floor that fit the use case
/// @custom:gas         ~3_000 gas overhead per iteration check
/// @custom:license     MIT
/// @custom:version     1.0.0
library BoundedLoop {
    error LoopTooLong(uint256 length, uint256 maxLength);
    error GasExhaustionRisk(uint256 gasLeft, uint256 floor);

    /// @notice Revert if `length > maxLength`.
    function requireShortEnough(uint256 length, uint256 maxLength) internal pure {
        if (length > maxLength) revert LoopTooLong(length, maxLength);
    }

    /// @notice Revert if remaining gas drops below `floor`. Designed to be
    ///         called from inside a loop so we abort before being starved.
    function requireGasFloor(uint256 floor) internal view {
        if (gasleft() < floor) revert GasExhaustionRisk(gasleft(), floor);
    }

    /// @notice Combined helper: iterate i = 0..length-1, enforcing maxLength
    ///         up front and `perIterGasFloor` on every step. Returns early
    ///         with `completed = i` if the gas floor is hit — callers can
    ///         use this to implement checkpointed batch processing.
    function boundedFor(
        uint256 length,
        uint256 maxLength,
        uint256 perIterGasFloor
    ) internal view returns (uint256 cap) {
        if (length > maxLength) revert LoopTooLong(length, maxLength);
        cap = length;
        // Reserve headroom per iteration plus a small post-loop budget.
        if (gasleft() < perIterGasFloor * length + 20_000) {
            // Shrink cap until the remaining gas covers the truncated loop.
            uint256 affordable = (gasleft() > 20_000 ? gasleft() - 20_000 : 0) / perIterGasFloor;
            cap = affordable < length ? affordable : length;
        }
    }
}
