# FlashLoanGuard

**Class:** C — Economics
**EVM:** Cancun or later (uses transient storage)
**Gas overhead per guarded call:** ~1 500 gas
**Related SWC:** SWC-107 (Reentrancy)

## What it protects against

Single-transaction flash-loan exploits where the attacker borrows, manipulates state, exfiltrates, and repays — all atomically. The guard:

- captures a snapshot at function entry via the integrator's `_invariantSnapshot()` hook;
- re-checks the snapshot at exit via `_checkInvariant(snap)`;
- reverts the entire call if the post-state is inconsistent with the pre-state.

The hooks are deliberately abstract: the integrator decides what "consistent" means (pool reserves ratio, collateralisation factor, total supply, etc.).

## How to use

```solidity
import {FlashLoanGuard} from "./security/FlashLoanGuard.sol";

contract Pool is FlashLoanGuard {
    uint256 public reservesA;
    uint256 public reservesB;

    function _invariantSnapshot() internal view override returns (bytes32) {
        // Cheapest summary that captures the invariant.
        return bytes32(reservesA * reservesB);
    }

    function _checkInvariant(bytes32 snap) internal view override returns (bool) {
        return bytes32(reservesA * reservesB) >= snap; // monotonic K
    }

    function swap(uint256 inA) external guarded {
        // ... swap logic ...
    }
}
```

## What it does not protect against

- **Multi-block manipulation.** This is a single-transaction guard; for multi-block oracle attacks use `OracleReaderTWAP`.
- **Exploits that happen to respect the snapshot but drain across separate entry points.** Audit your `_invariantSnapshot` carefully — it must be a true summary.
- **Reentrancy from the callee on a different contract.** Combine with `ReentrancyGuardTransient`.

## Notes

- Uses a transient slot (`keccak256("smc.templates.flashloan.guard.snapshot")`), so it costs ~100 gas per TLOAD/TSTORE.
- Single-entry per transaction: nested `guarded` calls revert with `AlreadyInside`.

## Testing

```bash
forge test --match-path test/economics/FlashLoanGuard.t.sol -vvv
```

Tests cover: invariant preserved (happy path), invariant broken (revert), nested entry revert.
