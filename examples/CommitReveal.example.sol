// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {CommitReveal} from "smc-templates/economics/CommitReveal.sol";

/// @notice Sealed-bid auction. Bidders commit a hash of their bid amount
///         in phase 1; reveal it in phase 2. The contract records the
///         highest bid revealed in time.
contract ExampleSealedBid is CommitReveal {
    address public highestBidder;
    uint256 public highestBid;

    event BidRevealed(address indexed bidder, uint256 amount);

    constructor() CommitReveal({_minDelay: 1, _maxAge: 256}) {}

    function _onReveal(address bidder, uint256, bytes calldata payload) internal override {
        uint256 bidValue = abi.decode(payload, (uint256));
        if (bidValue > highestBid) {
            highestBid = bidValue;
            highestBidder = bidder;
        }
        emit BidRevealed(bidder, bidValue);
    }
}
