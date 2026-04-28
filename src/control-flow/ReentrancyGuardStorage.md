# ReentrancyGuardStorage

**Class:** A — Control flow
**EVM:** any (no EIP-1153 required)
**Gas overhead per guarded call:** ~5 000 gas (warm SSTORE 2↔1 pattern)
**Related SWC:** SWC-107 (Reentrancy)

## What it protects against

Reentrant calls into guarded functions, both direct and cross-function. Functionally equivalent to `ReentrancyGuardTransient` — the choice between the two is purely about EVM availability.

Pick this template when the target chain has not yet enabled the Cancun fork (mainnet enabled June 2024; some L2s and sidechains lag behind). On a Cancun-or-later chain, prefer `ReentrancyGuardTransient` for the ~50× lower gas cost.

## How to use

```solidity
import {ReentrancyGuardStorage} from "./security/ReentrancyGuardStorage.sol";

contract MyVault is ReentrancyGuardStorage {
    function withdraw() external nonReentrant {
        // ... external call ...
    }
}
```

## What it does not protect against

- **Read-only reentrancy.** View functions are not subject to the modifier; an attacker can re-enter through them while the guard is set.
- **Cross-contract reentrancy on shared state.** Each contract's guard is independent; if A and B share storage and only A is guarded, B is still reachable.
- **Signature replay.** Different category — use `NonceGuard`.

## Notes

- The `_status` slot uses the `_NOT_ENTERED = 1` / `_ENTERED = 2` pattern: the slot never returns to zero after deployment, so every transition is a warm SSTORE (~2 900 gas) rather than a cold one (20 000 gas).
- The constructor sets `_status = _NOT_ENTERED`, so the very first guarded call has no extra cost relative to subsequent ones.

## Testing

```bash
forge test --match-path test/control-flow/ReentrancyGuardStorage.t.sol -vvv
```

Tests cover: direct reentrancy, normal reuse, gas bound.
