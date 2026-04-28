# NonceGuard

**Class:** B — Authorization
**EVM:** any
**Gas overhead per consume:** ~2 100 gas (warm SSTORE)
**Related SWC:** SWC-121 (Signature Replay)

## What it protects against

Replay of off-chain-authorized actions on the same chain. Two modes are provided so the integrator can match the use case:

| Mode      | Use when                                  | Storage shape                       |
|-----------|-------------------------------------------|-------------------------------------|
| monotonic | one signing pipeline per account          | `address → uint256` last-used nonce |
| bitmap    | parallel signatures, meta-tx relayers     | `address → word → 256-bit bitmap`   |

The two mappings are independent — pick one mode and only use that mode's helpers; the other compiles away.

## How to use

```solidity
import {NonceGuard} from "./security/NonceGuard.sol";

contract Relayer is NonceGuard {
    function relay(address signer, uint256 nonce, bytes calldata payload, bytes calldata sig) external {
        // monotonic mode
        _consumeMonotonic(signer, nonce);
        // ... verify signature, dispatch payload ...
    }
}
```

For bitmap mode, replace `_consumeMonotonic` with `_consumeBitmap`.

## What it does not protect against

- **Cross-chain replay.** The nonce mapping is local to this contract on this chain. Pair with `EIP712Signatures` so the signed digest itself is chain-bound.
- **Signer key compromise.** Off-chain concern.
- **Out-of-order signing.** In monotonic mode, signatures must be consumed in order — by design. If you need parallel signing, use bitmap mode.

## Notes

- Monotonic nonces start at 1; nonce 0 is never a valid first nonce.
- In bitmap mode, slot index = `nonce >> 8`, bit index = `nonce & 0xff`. The first 256 nonces share one slot; subsequent groups of 256 cost one cold SSTORE on first use.

## Testing

```bash
forge test --match-path test/authorization/NonceGuard.t.sol -vvv
```

Tests cover: monotonic happy path, monotonic out-of-order revert, bitmap happy path, bitmap double-consume revert.
