# AccessControlRoles

**Class:** B — Authorization
**EVM:** any
**Gas overhead per role check:** ~4 800 gas (cold) / ~2 100 gas (warm)
**Related SWC:** SWC-105 (Unprotected Ether Withdrawal)

## What it protects against

Mis-authorized invocation of privileged functions and the "one role for everything" anti-pattern. Each role is a `bytes32` key; accounts can hold any number of roles; each role has an admin role that may grant/revoke it. The default admin role (`0x00`) is self-managing.

## How to use

```solidity
import {AccessControlRoles} from "./security/AccessControlRoles.sol";

contract Treasury is AccessControlRoles {
    bytes32 public constant TREASURER_ROLE = keccak256("TREASURER_ROLE");

    constructor(address admin) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(TREASURER_ROLE, admin);
    }

    function transferTokens(address to, uint256 amt)
        external
        onlyRole(TREASURER_ROLE)
    {
        // ...
    }
}
```

## What it does not protect against

- **Compromise of an admin key.** Once an admin key is leaked, all roles below it are reachable. Mitigate via multisig or timelock at the admin layer.
- **Off-chain phishing of role holders.** No on-chain primitive can detect a holder voluntarily signing the wrong message.
- **Enumeration.** This template intentionally avoids per-role member lists. Reconstruct the active member set from `RoleGranted` / `RoleRevoked` events.

## Notes

- `renounceRole` only operates on `msg.sender` — there is no path for an admin to forcibly renounce on behalf of someone else.
- For ownership-style "one privileged account" use cases, prefer the lighter `OwnableTwoStep`.

## Testing

```bash
forge test --match-path test/authorization/AccessControlRoles.t.sol -vvv
```

Tests cover: grant/revoke happy path, missing-role revert, admin separation, renounceRole, role-admin transfer.
