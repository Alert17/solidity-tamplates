// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {FlashLoanGuard} from "smc-templates/economics/FlashLoanGuard.sol";

/// @notice AMM-style pool that asserts the constant-product invariant
///         (reservesA * reservesB monotonically non-decreasing) across
///         every guarded entry point.
contract ExamplePoolGuarded is FlashLoanGuard {
    uint256 public reservesA;
    uint256 public reservesB;

    event Swapped(uint256 inA, uint256 outB);

    function _invariantSnapshot() internal view override returns (bytes32) {
        return bytes32(reservesA * reservesB);
    }

    function _checkInvariant(bytes32 snap) internal view override returns (bool) {
        return bytes32(reservesA * reservesB) >= snap;
    }

    function swap(uint256 inA, uint256 outB) external guarded {
        reservesA += inA;
        reservesB -= outB;
        emit Swapped(inA, outB);
    }

    function seed(uint256 a, uint256 b) external {
        reservesA = a;
        reservesB = b;
    }
}
