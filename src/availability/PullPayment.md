# PullPayment

**Class:** D — Availability
**EVM:** any
**Related SWC:** SWC-113 (DoS with Failed Call), SWC-128 (DoS via Block Gas Limit).

## What it protects against

The DoS surface of batched push-payments: a single recipient whose `receive()` reverts or consumes too much gas can brick a whole payout batch. This template flips the flow — the contract records credits, and each recipient pulls their own.

Historic incidents of this class include the King of the Ether bidding-war contract (2016), and any auction/lottery contract where the "top bidder" is refunded via push.

## How to use

```solidity
import {PullPayment} from "./security/PullPayment.sol";

contract Auction is PullPayment {
    function outbid(address prev, uint256 prevAmount) internal {
        _credit(prev, prevAmount); // instead of prev.transfer(prevAmount)
    }
    // Recipients call `claimPayout()` whenever they want.
}
```

## What it does not protect against

- **Gas-griefing on pull.** A recipient that is a contract with an expensive `receive()` still burns *its own* gas, not the distributor's. That is the desired outcome.
- **Unclaimed dust economics.** If credits are never claimed, the ETH stays in the contract indefinitely. Combine with `EscapeHatch` if you need a sweep-after-expiry policy.

## Notes

- `claimPayoutFor(who)` is provided for relayers and gas-sponsored claims. The funds always go to `who`, so no signature is required.
- Reentrancy into `claimPayout` is harmless by construction — the credit is zeroed *before* the external call (checks-effects-interactions). The guard is therefore not required here; it can still be added for defence in depth.
- Invariant: `address(this).balance >= totalCredits()`.
