# OracleReaderChainlink

**Class:** C — Economics
**EVM:** any
**Gas overhead per read:** ~4 200 gas
**Related SWC:** SWC-114 (Transaction Order Dependence)

## What it protects against

Naive consumption of Chainlink price feeds. Without the validation layer the integrator is vulnerable to:

- **Stale answers** — heartbeat exceeded, feed unhealthy, feed paused.
- **Incomplete rounds** — `answeredInRound < roundId` indicates a feed in mid-update.
- **Out-of-range answers** — an upstream operator-side mistake or a feed-level circuit-breaker hit can produce values far outside the deployed application's modelling assumptions.

This template enforces the heartbeat, round-completeness, and `(minAnswer, maxAnswer)` bounds before returning a value.

## How to use

```solidity
import {OracleReaderChainlink} from "./security/OracleReaderChainlink.sol";

contract LendingDesk is OracleReaderChainlink {
    function setEthFeed(address feed) external onlyOwner {
        // 1 hour heartbeat, $100 .. $1_000_000 sanity bounds (8 decimals)
        _configureFeed(feed, 3600, 100e8, 1_000_000e8);
    }

    function ethPrice(address feed) public view returns (int256, uint8) {
        return _readChainlink(feed);
    }
}
```

## What it does not protect against

- **Compromise of Chainlink node operators.** A coordinated push of a wrong-but-in-range answer is not detectable from a single feed read. Combine with `OracleReaderTWAP` as a sanity layer.
- **Feeds with insufficient liveness on the integrator's chain.** Some L2s have lower-frequency feeds; pick `heartbeat` accordingly.
- **Decimals mismatch in downstream math.** The template returns `decimals` so the integrator can scale; misuse is on the integrator.

## Notes

- The `minAnswer < answer < maxAnswer` check is strict on both sides — this catches feeds that are pinned at their advertised min/max, which Chainlink uses to signal certain failure modes.
- For the canonical primary/fallback shape, layer with `OracleReaderTWAP`: Chainlink primary, TWAP sanity.

## Testing

```bash
forge test --match-path test/economics/OracleReaderChainlink.t.sol -vvv
```

Tests cover: happy read, stale answer revert, incomplete round revert, out-of-range answer revert, unconfigured feed revert.
