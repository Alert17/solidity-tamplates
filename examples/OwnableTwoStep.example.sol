// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {OwnableTwoStep} from "smc-templates/authorization/OwnableTwoStep.sol";

/// @notice A treasury contract that demonstrates how to gate privileged
///         actions behind the two-step owner transfer flow.
contract ExampleTreasury is OwnableTwoStep {
    event Spent(address indexed to, uint256 amount);

    constructor(address admin) OwnableTwoStep(admin) {}

    receive() external payable {}

    function spend(address to, uint256 amount) external onlyOwner {
        (bool ok,) = to.call{value: amount}("");
        require(ok, "spend failed");
        emit Spent(to, amount);
    }
}
