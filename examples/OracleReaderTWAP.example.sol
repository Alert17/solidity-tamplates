// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {OracleReaderTWAP} from "smc-templates/economics/OracleReaderTWAP.sol";

/// @notice Lending desk that uses a Uniswap V3 TWAP for collateral pricing.
///         Configures a 30-minute window with a 100 bp deviation budget.
contract ExampleLendingTWAP is OracleReaderTWAP {
    address public immutable pool;

    constructor(address _pool) {
        pool = _pool;
        _configurePool(_pool, 1800 /* seconds */, 100 /* bps */);
    }

    function priceTick() external view returns (int24 twapTick, int24 spotTick) {
        return _readTWAP(pool);
    }
}
