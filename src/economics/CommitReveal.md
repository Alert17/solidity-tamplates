# CommitReveal

**Class:** C — Economics
**EVM:** any
**Gas overhead:** ~4 800 gas (commit) + ~24 000 gas (reveal incl. integrator hook)
**Related SWC:** SWC-114 (Transaction Order Dependence)

## What it protects against

Sandwich and simple front-running attacks where an MEV searcher reads the user's intent off the public mempool and inserts a profitable transaction ahead of it. The two-phase flow hides the intent until the reveal:

- **Commit:** user submits `keccak256(abi.encode(sender, nonce, payload))`. Nothing about the payload is observable.
- **Reveal:** after `minCommitDelay` blocks (and before `maxCommitAge`), the user submits `(nonce, payload)`. Any divergence reverts.

The integrator's logic runs from the `_onReveal` hook, which receives the verified `payload` exactly as committed.

## How to use

```solidity
import {CommitReveal} from "./security/CommitReveal.sol";

contract SealedAuction is CommitReveal {
    constructor() CommitReveal({_minDelay: 1, _maxAge: 256}) {}

    function _onReveal(address bidder, uint256 nonce, bytes calldata payload) internal override {
        uint256 bidValue = abi.decode(payload, (uint256));
        // record bid for `bidder` ...
    }
}
```

## What it does not protect against

- **Block-builder reordering of revealed transactions.** Once the reveal is in the mempool, ordering attacks become possible again — the protection covers the commit window.
- **Long-range attacks on the underlying randomness.** If the commit is meant to seed randomness from `blockhash`, see `BoundedLoop` and the literature on commit-reveal randomness pitfalls.

## Notes

- Both `minCommitDelay` and `maxCommitAge` are in **blocks**, not seconds, to keep the protocol L2-portable.
- Each `(commitment hash)` can only be revealed once; replays revert with `AlreadyRevealed`.

## Testing

```bash
forge test --match-path test/economics/CommitReveal.t.sol -vvv
```

Tests cover: happy commit/reveal, too-early reveal revert, too-late reveal revert, double-reveal revert, hash mismatch revert.
