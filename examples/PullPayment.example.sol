// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {PullPayment} from "smc-templates/availability/PullPayment.sol";

/// @notice A king-of-the-hill style game where the throne pays out the
///         previous holder. Push payments would let a malicious previous
///         king brick the contract by reverting in `receive()`. PullPayment
///         removes that DoS surface.
contract ExampleKingOfTheHill is PullPayment {
    address public king;
    uint256 public crownPrice;

    event KingDethroned(address indexed previous, address indexed next, uint256 newPrice);

    function takeCrown() external payable {
        require(msg.value > crownPrice, "bid too low");
        address previous = king;
        uint256 refundable = crownPrice;
        king = msg.sender;
        crownPrice = msg.value;
        if (previous != address(0) && refundable > 0) {
            _credit(previous, refundable);
        }
        emit KingDethroned(previous, msg.sender, msg.value);
    }
}
