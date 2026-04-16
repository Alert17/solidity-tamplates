// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {OracleReaderTWAP, IUniswapV3PoolObservable} from "smc-templates/economics/OracleReaderTWAP.sol";

/// @dev Mock Uniswap V3 pool with configurable observations.
contract MockV3Pool is IUniswapV3PoolObservable {
    int56 public startCumulative;
    int56 public endCumulative;
    bool public observeReverts;
    int24 public currentTick;

    function setObservations(int56 start, int56 end) external {
        startCumulative = start;
        endCumulative = end;
    }

    function setObserveReverts(bool v) external {
        observeReverts = v;
    }

    function setTick(int24 t) external {
        currentTick = t;
    }

    function observe(uint32[] calldata)
        external
        view
        returns (int56[] memory cumulatives, uint160[] memory liquidity)
    {
        if (observeReverts) revert("OLD");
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

contract Reader is OracleReaderTWAP {
    function configurePool(address pool, uint32 window, uint16 bps) external {
        _configurePool(pool, window, bps);
    }
    function read(address pool) external view returns (int24 twap, int24 spot) {
        return _readTWAP(pool);
    }
}

contract OracleReaderTWAPTest is Test {
    MockV3Pool pool;
    Reader reader;
    uint32 constant WINDOW = 600;

    function setUp() public {
        pool = new MockV3Pool();
        reader = new Reader();
        reader.configurePool(address(pool), WINDOW, 100); // 100 bps = 100 ticks
    }

    function test_ReturnsMeanTick() public {
        // delta = 600 * 200000 → mean tick = 200000
        pool.setObservations(0, int56(uint56(WINDOW)) * 200_000);
        pool.setTick(200_000);
        (int24 twap, int24 spot) = reader.read(address(pool));
        assertEq(twap, 200_000);
        assertEq(spot, 200_000);
    }

    function test_DeviationRevertsWhenSpotTooFar() public {
        pool.setObservations(0, int56(uint56(WINDOW)) * 200_000);
        pool.setTick(200_150); // 150-tick deviation, budget is 100
        vm.expectRevert();
        reader.read(address(pool));
    }

    function test_InsufficientObservationsReverts() public {
        pool.setObserveReverts(true);
        vm.expectRevert(OracleReaderTWAP.InsufficientObservations.selector);
        reader.read(address(pool));
    }

    function test_UnconfiguredPoolReverts() public {
        address other = address(0xBEEF);
        vm.expectRevert(OracleReaderTWAP.InvalidConfig.selector);
        reader.read(other);
    }

    function test_WindowTooSmallReverts() public {
        vm.expectRevert(OracleReaderTWAP.WindowTooSmall.selector);
        reader.configurePool(address(pool), 30, 100);
    }

    function test_ZeroBpsReverts() public {
        vm.expectRevert(OracleReaderTWAP.InvalidConfig.selector);
        reader.configurePool(address(pool), WINDOW, 0);
    }

    function test_NegativeTicksRoundTowardNegInf() public {
        // delta = -1, window = 600 → mean should be -1 (not 0)
        pool.setObservations(0, int56(-1));
        pool.setTick(-1);
        (int24 twap,) = reader.read(address(pool));
        assertEq(twap, -1);
    }
}
