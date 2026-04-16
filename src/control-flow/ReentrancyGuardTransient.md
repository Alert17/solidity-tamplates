# ReentrancyGuardTransient

**Class:** A — Control flow
**EVM:** cancun or later (requires EIP-1153)
**Gas overhead per guarded call:** ≈100 gas (TSTORE + TLOAD)
**Related SWC:** SWC-107 (Reentrancy)

## What it protects against

Reentrant calls into guarded functions — both direct (attacker contract's `receive()` calls the victim back) and cross-function (attacker's `receive()` calls a *different* guarded function on the same contract).

Classical exploits: The DAO (2016, $60M), Cream Finance ERC-777 reentrancy (2021, $130M), Siren (2022, $0.35M), Fei Protocol (2022, $80M).

## How to use

```solidity
import {ReentrancyGuardTransient} from "./security/ReentrancyGuardTransient.sol";

contract MyVault is ReentrancyGuardTransient {
    function withdraw() external nonReentrant {
        // ... external call ...
    }
}
```

## What it does not protect against

- **Read-only reentrancy.** A reentrant call that only *reads* state during an inconsistent moment (e.g. between balance update and event emission) is not blocked by this template. Use `BoundedLoop` + careful CEI, or add a `nonReentrant` view guard if needed.
- **Cross-contract reentrancy on shared state.** If contracts A and B share a storage proxy and only A is guarded, B can still enter re-entrantly.
- **Signature replay.** Unrelated class; use `NonceGuard`.

## Notes

- The guard uses a keccak256-namespaced transient slot to avoid collisions with inheriting contracts that use transient storage for other purposes.
- TSTORE/TLOAD cost 100 gas each (vs. 5000 for first-time SSTORE on the storage-backed version). The transient variant is the default choice wherever EVM ≥ Cancun is available.
- For chains that have not yet enabled Cancun, use `ReentrancyGuardStorage` instead.

## Testing

```bash
forge test --match-path test/control-flow/ReentrancyGuardTransient.t.sol -vvv
```

Tests cover: direct reentrancy, cross-function reentrancy, normal two-tx reuse, gas bound.
