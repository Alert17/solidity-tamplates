# EIP712Signatures

**Class:** B — Authorization
**EVM:** any
**Gas overhead per verify:** ~3 200 gas (immutable domain separator path)
**Related SWC:** SWC-121 (Signature Replay), SWC-122 (Lack of Signature Verification)

## What it protects against

Off-chain typed-data signatures verified on-chain. The template provides:

- **Cached domain separator** with chainId-aware re-derivation: a chain hard fork that bumps `chainid` invalidates pre-signed messages automatically.
- **Strict ecrecover wrapper** that rejects malformed signatures (length ≠ 65), low-`s` violations (EIP-2), and any recovery to `address(0)` (the canonical "wrong v" path).
- **Externally exposed `DOMAIN_SEPARATOR()`** so off-chain signers can reproduce exactly what the contract will hash.

## How to use

```solidity
import {EIP712Signatures} from "./security/EIP712Signatures.sol";

contract Permit is EIP712Signatures {
    bytes32 private constant _PERMIT_TYPEHASH =
        keccak256("Permit(address spender,uint256 value,uint256 nonce,uint256 deadline)");

    constructor() EIP712Signatures("MyApp", "1") {}

    function permit(
        address signer,
        address spender,
        uint256 value,
        uint256 nonce,
        uint256 deadline,
        bytes calldata signature
    ) external {
        bytes32 structHash = keccak256(abi.encode(_PERMIT_TYPEHASH, spender, value, nonce, deadline));
        bytes32 digest = _hashTypedData(structHash);
        require(_recover(digest, signature) == signer, "bad signer");
        // ...
    }
}
```

## What it does not protect against

- **Replay on the same chain.** This template only verifies the signature is well-formed and chain-bound; pair with `NonceGuard` to prevent multi-use of a given signature.
- **Compromise of the signer's key.** Off-chain concern.
- **Front-running of the signed action.** Unrelated; combine with `CommitReveal` if mempool exposure is the issue.

## Notes

- The `_TYPE_HASH` constant matches the EIP-712 v4 domain.
- The low-`s` upper bound is `secp256k1.n / 2`, matching EIP-2.

## Testing

```bash
forge test --match-path test/authorization/EIP712Signatures.t.sol -vvv
```

Tests cover: valid signature, replay on forked chain, malleability rejection, length-mismatch rejection, zero-signer rejection.
