// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {EscapeHatch} from "smc-templates/availability/EscapeHatch.sol";
import {OwnableTwoStep} from "smc-templates/authorization/OwnableTwoStep.sol";
import {PullPayment} from "smc-templates/availability/PullPayment.sol";

/// @notice A vault wired through the canonical OwnableTwoStep + EscapeHatch +
///         PullPayment stack. Demonstrates the typical layering:
///         OwnableTwoStep gates pause; EscapeHatch provides the deadman; the
///         emergency exit path uses PullPayment for the actual withdrawal.
contract ExampleEmergencyVault is OwnableTwoStep, EscapeHatch, PullPayment {
    constructor(address admin, uint64 deadmanIntervalSeconds)
        OwnableTwoStep(admin)
        EscapeHatch(deadmanIntervalSeconds)
    {}

    function _authorizePause() internal view override {
        if (msg.sender != owner()) revert NotOwner(msg.sender);
    }

    function deposit() external payable whenNotPaused {
        _credit(msg.sender, msg.value);
    }

    /// @notice Emergency-only withdrawal: only callable after escape mode entered.
    function emergencyClaim() external returns (uint256) {
        require(emergency(), "not in emergency");
        return claimPayout();
    }
}
