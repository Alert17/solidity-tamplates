// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, StdInvariant} from "forge-std/Test.sol";
import {OracleReaderTWAP, IUniswapV3PoolObservable} from "smc-templates/economics/OracleReaderTWAP.sol";

contract _MockPool is IUniswapV3PoolObservable {
    int56 public startCumulative;
    int56 public endCumulative;
    int24 public currentTick;

    function setObservations(int56 start, int56 end) external {
        startCumulative = start;
        endCumulative = end;
    }

    function setTick(int24 t) external {
        currentTick = t;
    }

    function observe(uint32[] calldata)
        external
        view
        returns (int56[] memory cumulatives, uint160[] memory liquidity)
    {
        cumulatives = new int56[](2);
        cumulatives[0] = startCumulative;
        cumulatives[1] = endCumulative;
        liquidity = new uint160[](2);
    }

    function slot0()
        external
        view
        returns (uint160, int24 tick, uint16, uint16, uint16, uint8, bool)
    {
        return (0, currentTick, 0, 0, 0, 0, false);
    }
}

contract _Reader is OracleReaderTWAP {
    function configurePool(address pool, uint32 window, uint16 bps) external {
        _configurePool(pool, window, bps);
    }

    function readNoRevert(address pool) external view returns (bool ok, int24 twap, int24 spot) {
        try this.readExt(pool) returns (int24 t, int24 s) {
            return (true, t, s);
        } catch {
            return (false, 0, 0);
        }
    }

    function readExt(address pool) external view returns (int24, int24) {
        return _readTWAP(pool);
    }
}

/// @dev Stateful handler that perturbs the mock pool with random observations
///      and ticks, then reads through the reader.
contract _TwapHandler is Test {
    _MockPool public pool;
    _Reader public reader;
    uint16 public constant MAX_DEV_BPS = 100;

    constructor(_MockPool _p, _Reader _r) {
        pool = _p;
        reader = _r;
    }

    function tweakObservations(int56 a, int56 b) external {
        pool.setObservations(a, b);
    }

    function tweakTick(int24 t) external {
        pool.setTick(t);
    }

    function probe() external view returns (bool ok, int24 twap, int24 spot) {
        return reader.readNoRevert(address(pool));
    }
}

/// @notice Invariant: every successful TWAP read respects the configured
///         deviation budget (|spot - twap| <= MAX_DEV_BPS). Section 4.6.3,
///         item 2.
contract OracleReaderTWAPInvariants is StdInvariant, Test {
    _MockPool internal pool;
    _Reader internal reader;
    _TwapHandler internal h;

    function setUp() public {
        pool = new _MockPool();
        reader = new _Reader();
        reader.configurePool(address(pool), 600, 100);
        h = new _TwapHandler(pool, reader);
        targetContract(address(h));
    }

    function invariant_DeviationBound() public view {
        (bool ok, int24 twap, int24 spot) = h.probe();
        if (!ok) return;
        int256 diff = int256(spot) - int256(twap);
        uint256 absDiff = diff < 0 ? uint256(-diff) : uint256(diff);
        assertLe(absDiff, uint256(uint16(h.MAX_DEV_BPS())));
    }
}
