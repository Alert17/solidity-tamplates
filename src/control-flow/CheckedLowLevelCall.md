# CheckedLowLevelCall

**Class:** A — Control flow
**EVM:** any
**Gas overhead per call:** ~180 gas
**Related SWC:** SWC-104 (Unchecked Call Return Value)

## What it protects against

Naked low-level calls (`target.call`, `target.staticcall`, `target.delegatecall`) drop the `success` boolean on the floor unless the developer remembers to check it. When the call *does* fail, the revert reason from the callee is also lost, leaving the integrator with a useless "call failed" generic error. This template:

- explicitly reverts on `success == false`;
- bubbles the callee's revert data verbatim, so nested error messages survive;
- rejects calls to addresses with no code (a frequent bug after a contract self-destructs or after a misconfigured upgrade);
- exposes typed errors (`CallFailed`, `StaticCallFailed`, `DelegateCallFailed`, `TargetHasNoCode`) for off-chain log parsing.

## How to use

```solidity
import {CheckedLowLevelCall} from "./security/CheckedLowLevelCall.sol";

contract Forwarder {
    using CheckedLowLevelCall for address;

    function forward(address target, bytes calldata data) external payable {
        target.callChecked(msg.value, data);
    }
}
```

## What it does not protect against

- **Reentrancy from the callee.** Combine with `ReentrancyGuardTransient` (or `ReentrancyGuardStorage`).
- **Logic bugs in the callee.** A `success` return value only proves the callee did not revert.
- **delegatecall storage collisions.** That is an architectural concern; use upgradeable-proxy storage layouts.

## Testing

```bash
forge test --match-path test/control-flow/CheckedLowLevelCall.t.sol -vvv
```

Tests cover: success path, callee revert with data, callee revert without data, no-code target, delegatecall path.
