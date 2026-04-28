// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, StdInvariant} from "forge-std/Test.sol";
import {AccessControlRoles} from "smc-templates/authorization/AccessControlRoles.sol";

contract _RolesTarget is AccessControlRoles {
    bytes32 public constant ROLE_OP = keccak256("OP");

    constructor(address admin) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _setRoleAdmin(ROLE_OP, DEFAULT_ADMIN_ROLE);
    }
}

/// @dev Stateful handler: random callers attempt grants and revokes.
contract _RolesHandler is Test {
    _RolesTarget public t;
    address public admin;
    bytes32 public roleOp;

    constructor(_RolesTarget _t, address _admin) {
        t = _t;
        admin = _admin;
        roleOp = t.ROLE_OP();
    }

    function tryGrant(address caller, address target) public {
        vm.prank(caller);
        try t.grantRole(roleOp, target) {} catch {}
    }

    function tryRevoke(address caller, address target) public {
        vm.prank(caller);
        try t.revokeRole(roleOp, target) {} catch {}
    }

    function tryRenounce(address caller) public {
        vm.prank(caller);
        try t.renounceRole(roleOp) {} catch {}
    }
}

/// @notice Invariant: only the admin of OP_ROLE (i.e. holders of
///         DEFAULT_ADMIN_ROLE) ever successfully grants OP_ROLE. The
///         post-condition is that the admin's own role is preserved across
///         arbitrary call sequences from non-admin callers. Section 4.6.3,
///         item 1 (partial — covers the "admin-role persistence" surface).
contract AccessControlRolesInvariants is StdInvariant, Test {
    _RolesTarget internal t;
    _RolesHandler internal h;
    address internal admin = address(0xA);

    function setUp() public {
        t = new _RolesTarget(admin);
        h = new _RolesHandler(t, admin);
        targetContract(address(h));
    }

    function invariant_AdminRolePersistent() public view {
        assertTrue(t.hasRole(t.DEFAULT_ADMIN_ROLE(), admin));
    }
}
