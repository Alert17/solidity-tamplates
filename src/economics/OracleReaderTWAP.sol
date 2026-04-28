// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal subset of the Uniswap V3 pool interface needed for the
///         observe()-based TWAP read. Declared locally so the template has
///         no external dependency.
interface IUniswapV3PoolObservable {
    function observe(uint32[] calldata secondsAgos)
        external
        view
        returns (int56[] memory tickCumulatives, uint160[] memory);

    function slot0()
        external
        view
        returns (
            uint160 sqrtPriceX96,
            int24 tick,
            uint16 observationIndex,
            uint16 observationCardinality,
            uint16 observationCardinalityNext,
            uint8 feeProtocol,
            bool unlocked
        );
}

/// @title       OracleReaderTWAP
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Reads a Uniswap V3 TWAP with a sanity check against the current
///              spot tick. Returns the arithmetic-mean tick over `twapWindow`
///              seconds, and reverts if:
///                – the pool does not carry enough observations for the window;
///                – the spot-vs-TWAP deviation exceeds `maxDeviationBps`.
///
///              This is the canonical mitigation against flash-loan-driven
///              oracle manipulation (Harvest, bZx, Cream, etc.).
/// @custom:class       C
/// @custom:swc         SWC-114
/// @custom:stride      Tampering (economic contour)
/// @custom:invariant   |spotTick - twapTick| <= maxDeviationBps; window >= 60s
/// @custom:limitation  pools must carry observations covering twapWindow; not for low-liquidity pools
/// @custom:gas         ~12_000 gas per _readTWAP (observe() + slot0() + arithmetic)
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract OracleReaderTWAP {
    error WindowTooSmall();
    error InsufficientObservations();
    error DeviationTooHigh(int24 spotTick, int24 twapTick, uint256 bps);
    error InvalidConfig();

    /// @dev Per-pool configuration, keyed by pool address.
    struct PoolConfig {
        uint32 twapWindow; // seconds, typically 600..3600
        uint16 maxDeviationBps; // 10000 = 100%
    }

    /// @dev Intended to be populated by `_configurePool` in the integrator.
    mapping(address => PoolConfig) private _config;

    event PoolConfigured(address indexed pool, uint32 twapWindow, uint16 maxDeviationBps);

    /// @notice Configure the TWAP window and deviation budget for a pool.
    /// @dev    The integrator is responsible for access-controlling this;
    ///         we intentionally do not bake in an owner modifier so that
    ///         OwnableTwoStep or AccessControlRoles can be layered on top.
    function _configurePool(address pool, uint32 twapWindow, uint16 maxDeviationBps) internal {
        if (twapWindow < 60) revert WindowTooSmall();
        if (maxDeviationBps == 0 || maxDeviationBps > 10_000) revert InvalidConfig();
        _config[pool] = PoolConfig({twapWindow: twapWindow, maxDeviationBps: maxDeviationBps});
        emit PoolConfigured(pool, twapWindow, maxDeviationBps);
    }

    function poolConfig(address pool) public view returns (PoolConfig memory) {
        return _config[pool];
    }

    /// @notice Returns the arithmetic-mean tick over `twapWindow` seconds.
    /// @return twapTick the time-weighted average tick
    /// @return spotTick the current (latest) pool tick
    function _readTWAP(address pool) internal view returns (int24 twapTick, int24 spotTick) {
        PoolConfig memory cfg = _config[pool];
        if (cfg.twapWindow == 0) revert InvalidConfig();

        uint32[] memory secondsAgos = new uint32[](2);
        secondsAgos[0] = cfg.twapWindow;
        secondsAgos[1] = 0;

        try IUniswapV3PoolObservable(pool).observe(secondsAgos) returns (
            int56[] memory tickCumulatives, uint160[] memory
        ) {
            int56 delta = tickCumulatives[1] - tickCumulatives[0];
            // Arithmetic mean tick = delta / window. Round toward negative infinity
            // to match Uniswap's own `OracleLibrary.consult()` behaviour.
            int24 mean = int24(delta / int56(uint56(cfg.twapWindow)));
            if (delta < 0 && (delta % int56(uint56(cfg.twapWindow)) != 0)) mean--;
            twapTick = mean;
        } catch {
            revert InsufficientObservations();
        }

        (, spotTick,,,,,) = IUniswapV3PoolObservable(pool).slot0();

        // Deviation check. We compare ticks directly; 1 tick ≈ 0.01%.
        int256 diff = int256(spotTick) - int256(twapTick);
        uint256 absDiff = diff < 0 ? uint256(-diff) : uint256(diff);
        // 1 bp = 1 tick in Uni V3 by construction (1.0001^1 - 1 ≈ 0.01%).
        if (absDiff > cfg.maxDeviationBps) {
            revert DeviationTooHigh(spotTick, twapTick, absDiff);
        }
    }
}
