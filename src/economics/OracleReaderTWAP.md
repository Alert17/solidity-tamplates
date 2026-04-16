# OracleReaderTWAP

**Class:** C — Economics
**EVM:** any
**Related SWC:** no direct SWC; this mitigates the oracle-manipulation class documented in the DeFi-attacks SoK (Zhou et al., 2023).

## What it protects against

Flash-loan-driven spot-price manipulation on Uniswap V3 pools used as price oracles. By reading the time-weighted average tick over a configurable window and cross-checking it against the current spot tick, the template rejects reads during the single-block price excursions that power attacks like bZx (2020), Harvest (2020), Cream (2021), Mango (2022).

## How to use

```solidity
import {OracleReaderTWAP} from "./security/OracleReaderTWAP.sol";

contract Pricer is OracleReaderTWAP {
    constructor(address pool) {
        _configurePool(pool, 1_800 /* 30 min window */, 200 /* 2% budget */);
    }
    function price(address pool) external view returns (int24 twapTick) {
        (twapTick, ) = _readTWAP(pool);
    }
}
```

## Parameter choices

- **`twapWindow`**: minimum 60 s; typical 600–3600 s. Longer windows make manipulation more expensive (attacker must hold the manipulated price for the entire window in the face of arbitrageurs) but also make the reading more lagging.
- **`maxDeviationBps`**: interpreted as ticks of deviation. Uniswap V3's tick math makes 1 tick ≈ 1 basis point, so a budget of `100` permits ~1% spot-vs-TWAP divergence. Tighter is safer but rejects more legitimate reads during volatile markets.

## What it does not protect against

- **Oracle itself being the target.** If the pool has tiny liquidity, an attacker can sustain a manipulated TWAP for the whole window and the template will happily return the manipulated value. Use deep pools.
- **Pools without sufficient historical observations.** The template reverts with `InsufficientObservations()`; consumer must either (a) pre-warm cardinality via `increaseObservationCardinalityNext`, or (b) pick a window shorter than the pool's current history.

## Notes

- Deviation is computed as an absolute tick delta — you do not need to worry about signed subtraction.
- The template does not itself charge the integrator for owner access on `_configurePool`; combine with `OwnableTwoStep` or `AccessControlRoles`.
- Negative-tick rounding matches Uniswap's own `OracleLibrary.consult()` (floor toward −∞).
