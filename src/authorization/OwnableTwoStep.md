# OwnableTwoStep

**Class:** B — Authorization
**EVM:** any
**Related SWC:** SWC-105 (Unprotected Ether Withdrawal) where ownership is the gate; no direct SWC for two-step transfer specifically.

## What it protects against

- Typo-transfers: `transferOwnership(0xDEAD…)` where the target address is malformed.
- Transfers to contracts that cannot act as owner (non-EOA without admin functions).
- Single-call `renounceOwnership()` footguns where an admin accidentally renounces and permanently bricks upgradability / pause / withdraw.

## How to use

```solidity
import {OwnableTwoStep} from "./security/OwnableTwoStep.sol";

contract Protocol is OwnableTwoStep {
    constructor(address admin) OwnableTwoStep(admin) {}
    function setFee(uint256 bps) external onlyOwner { /* ... */ }
}
```

Transferring ownership now requires two transactions:

```text
current_owner.transferOwnership(new_owner)  // pending
new_owner.acceptOwnership()                 // committed
```

Renouncing requires two transactions by the current owner:

```text
owner.armRenounce()
owner.renounceOwnership()
```

Either half of an armed renounce can be cancelled by `disarmRenounce()` or by an ordinary `transferOwnership` (which implicitly disarms).

## What it does not protect against

- **Compromised owner key.** If the owner key is stolen, the attacker can run both sides of any flow.
- **Governance takeover.** This template is for single-key ownership; for governance-driven admin, layer a timelock + multisig in front of the owner slot.

## Notes

- Events: `OwnershipTransferStarted`, `OwnershipTransferred`, `RenounceArmed`, `RenounceDisarmed`.
- Errors are custom (`NotOwner`, `NotPendingOwner`, `ZeroAddress`, `RenounceNotArmed`) to keep revert reasons cheap and grep-able in forensic traces.
