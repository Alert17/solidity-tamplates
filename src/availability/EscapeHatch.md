# EscapeHatch

**Class:** D — Availability
**EVM:** any
**Gas overhead per emergency entry:** ~5 800 gas
**Related SWC:** SWC-106 (Unprotected Self-Destruct), SWC-128

## What it protects against

A live exploit and an absent operator. The template provides three independent levers:

- **Pause.** Disable all `whenNotPaused` functions instantly. Used to stop active drains.
- **Emergency mode.** Pre-arranged exit path: once entered, the integrator's `whenEmergency` flow becomes available (typically a pro-rata refund or asset migration).
- **Deadman switch.** If the privileged role does not heartbeat within `deadmanInterval`, *anyone* may flip the contract into emergency mode. This protects users when the operator goes silent.

## How to use

```solidity
import {EscapeHatch} from "./security/EscapeHatch.sol";
import {OwnableTwoStep} from "./security/OwnableTwoStep.sol";

contract Vault is OwnableTwoStep, EscapeHatch {
    constructor(address admin)
        OwnableTwoStep(admin)
        EscapeHatch(30 days /* deadman interval */)
    {}

    function _authorizePause() internal view override {
        if (msg.sender != owner()) revert NotOwner(msg.sender);
    }

    function withdraw() external whenNotPaused {
        // ... normal flow ...
    }
}
```

## What it does not protect against

- **State already drained before pause.** If the attacker is faster than the operator, pausing only stops further damage.
- **Malicious operator using pause to harm users.** Combine the privileged role with a timelock and/or a multisig. The deadman path is the user-side counterweight.
- **Misconfigured `deadmanInterval`.** Too long → operator can disappear and users wait. Too short → benign maintenance windows trigger emergency mode.

## Notes

- `_emergency` is monotonic — once entered, the contract cannot return to normal operation. This is intentional: it makes the integrator design a deliberate migration path rather than a flap-prone `unEmergency`.
- The integrator must override `_authorizePause`. The template intentionally does not bake in an owner role so that `OwnableTwoStep` or `AccessControlRoles` can be layered on top per the composition matrix.

## Testing

```bash
forge test --match-path test/availability/EscapeHatch.t.sol -vvv
```

Tests cover: pause/unpause, unauthorized caller revert, deadman path success, deadman path before deadline revert, emergency entry monotonic.
