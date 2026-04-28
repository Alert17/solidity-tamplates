# Bytes32Utils

**Class:** * (utils)
**EVM:** any
**Gas overhead:** pure helpers; no storage access

## What it provides

Slot-oriented helpers around `bytes32`:

- `namespacedSlot(string)` — derives a deterministic, collision-resistant storage slot for the given namespace string. Used internally by templates that pick custom slots (`ReentrancyGuardTransient`, `FlashLoanGuard`).
- `fromAddress(address) → bytes32` and `toAddress(bytes32) → address` — packing/unpacking with the canonical right-aligned EVM convention.
- `eq(bytes32, bytes32)` — self-documenting equality (Solidity's `==` is already constant-time on `bytes32`; this exists so security-sensitive call sites are explicit).
- `isZero(bytes32)` — zero-word check.

## How to use

```solidity
import {Bytes32Utils} from "./security/Bytes32Utils.sol";

contract Vault {
    bytes32 private constant _GUARD_SLOT = Bytes32Utils.namespacedSlot("vault.guard");
}
```

## Notes

- Internal helper module. Listed in the composition matrix as `compatible: *` — it never conflicts with another template.
- All functions are `pure`; no SLOAD/SSTORE.

## Testing

```bash
forge test --match-path test/utils/Bytes32Utils.t.sol -vvv
```
