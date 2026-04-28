# BoundedLoop

**Class:** D — Availability
**EVM:** any
**Gas overhead per check:** ~3 000 gas (bound + gas-floor pair)
**Related SWC:** SWC-128 (DoS With Block Gas Limit)

## What it protects against

Two flavours of availability bug that share the same root cause — caller-controlled iteration:

- **Block-gas-limit DoS.** A user supplies an array large enough that iterating over it exceeds the block gas limit. The transaction always reverts. If this transaction is on a critical path (e.g. closing a market, distributing rewards), the protocol is permanently stuck unless an admin can prune the input.
- **Per-call gas exhaustion.** Even when the loop fits, the caller pays an unbounded amount of gas, which is a griefing vector against batch processors.

The library exposes three primitives:

- `requireShortEnough(length, maxLength)` — hard cap.
- `requireGasFloor(floor)` — tripwire inside a loop body.
- `boundedFor(length, maxLength, perIterGasFloor)` — combined helper that returns a *truncated* iteration count when remaining gas is too low. Callers can use this to implement checkpointed batch processing.

## How to use

```solidity
import {BoundedLoop} from "./security/BoundedLoop.sol";

contract Distributor {
    using BoundedLoop for uint256;

    function distribute(address[] calldata recipients) external {
        uint256 cap = BoundedLoop.boundedFor(recipients.length, 200, 30_000);
        for (uint256 i = 0; i < cap; ++i) {
            // ... per-recipient work ...
        }
        // If cap < recipients.length, the caller resumes from index `cap` next call.
    }
}
```

## What it does not protect against

- **DoS rooted in storage growth.** If the bug is "the array keeps growing forever", capping iteration only delays the problem. Combine with admin-controlled pruning.
- **Gas-griefing on a single iteration's external call.** A malicious recipient that consumes most of the inner gas budget can starve subsequent iterations even with a per-iter floor — pair with `try`/`catch` and `gas:` budgets on the inner call.

## Notes

- The 20 000 gas reserve in `boundedFor` is a heuristic for post-loop epilogues (event emission, balance update). Adjust if your epilogue is heavier.
- This template is a *convention*, not magic: an integrator who writes `for (i = 0; i < arr.length; ++i)` straight into a contract gains nothing from the library being present.

## Testing

```bash
forge test --match-path test/availability/BoundedLoop.t.sol -vvv
```

Tests cover: hard-cap revert, gas-floor revert, truncated iteration, happy path.
