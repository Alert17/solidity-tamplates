# TimestampUtils

**Class:** * (utils)
**EVM:** any
**Gas overhead:** pure helpers; no storage access
**Related SWC:** SWC-116 (Timestamp Dependence)

## What it provides

Helpers to reason about `block.timestamp` deadlines and monotonic intervals without overflow surprises.

- `isExpired(deadline)` and `isReady(readyAt)` — monotonic boolean tripwires.
- `remaining(deadline)` and `elapsed(reference)` — saturating subtraction; never wraps below zero.
- `deadline(offset)` — `block.timestamp + offset` with explicit overflow check (relevant for very large offsets that the integrator sources from caller input).

## How to use

```solidity
import {TimestampUtils} from "./security/TimestampUtils.sol";

contract Lock {
    uint256 public unlockAt;

    function arm(uint256 lockSeconds) external {
        unlockAt = TimestampUtils.deadline(lockSeconds);
    }

    function withdraw() external {
        require(TimestampUtils.isReady(unlockAt), "still locked");
        // ...
    }
}
```

## Notes

- Internal helper module. Listed in the composition matrix as `compatible: *`.
- All comparison helpers are `view`; only the overflow-checking `deadline(offset)` may revert.

## Testing

```bash
forge test --match-path test/utils/TimestampUtils.t.sol -vvv
```
