// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {BoundedLoop} from "smc-templates/availability/BoundedLoop.sol";

/// @notice Batch distributor that bounds iteration length and per-iteration
///         gas. Returns the number of recipients actually paid so the caller
///         can resume from that index next call.
contract ExampleBatchDistributor {
    using BoundedLoop for uint256;

    event Paid(address indexed who, uint256 amount, uint256 indexed batchIndex);

    function distribute(address[] calldata recipients, uint256 amount)
        external
        payable
        returns (uint256 paidCount)
    {
        uint256 cap = BoundedLoop.boundedFor(recipients.length, 200, 30_000);
        for (uint256 i = 0; i < cap; ++i) {
            BoundedLoop.requireGasFloor(20_000);
            (bool ok,) = recipients[i].call{value: amount}("");
            require(ok, "send failed");
            emit Paid(recipients[i], amount, i);
        }
        paidCount = cap;
    }
}
