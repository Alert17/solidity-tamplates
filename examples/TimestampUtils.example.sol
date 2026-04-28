// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TimestampUtils} from "smc-templates/utils/TimestampUtils.sol";

/// @notice Time-locked vault that uses TimestampUtils to compute deadlines
///         and surface remaining time without underflow surprises.
contract ExampleTimeLock {
    address public immutable beneficiary;
    uint256 public unlockAt;

    constructor(address b) {
        beneficiary = b;
    }

    receive() external payable {}

    function arm(uint256 lockSeconds) external {
        require(msg.sender == beneficiary, "not beneficiary");
        unlockAt = TimestampUtils.deadline(lockSeconds);
    }

    function remaining() external view returns (uint256) {
        return TimestampUtils.remaining(unlockAt);
    }

    function withdraw() external {
        require(msg.sender == beneficiary, "not beneficiary");
        require(TimestampUtils.isReady(unlockAt), "still locked");
        (bool ok,) = beneficiary.call{value: address(this).balance}("");
        require(ok, "withdraw failed");
    }
}
