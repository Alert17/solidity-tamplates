// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {OracleReaderChainlink} from "smc-templates/economics/OracleReaderChainlink.sol";
import {OwnableTwoStep} from "smc-templates/authorization/OwnableTwoStep.sol";

/// @notice Lending desk that consumes a Chainlink ETH/USD feed with full
///         validation (heartbeat, round completeness, sanity bounds).
contract ExampleLendingChainlink is OwnableTwoStep, OracleReaderChainlink {
    constructor(address admin) OwnableTwoStep(admin) {}

    /// @notice Owner-gated configuration. Heartbeat 1 hour; sanity bounds
    ///         100..1_000_000 with 8 decimals (Chainlink ETH/USD convention).
    function setEthFeed(address feed) external onlyOwner {
        _configureFeed(feed, 3600, int192(100e8), int192(1_000_000e8));
    }

    function ethPrice(address feed) external view returns (int256, uint8) {
        return _readChainlink(feed);
    }
}
