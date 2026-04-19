// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {AccessControlRoles} from "smc-templates/authorization/AccessControlRoles.sol";

contract Target is AccessControlRoles {
    bytes32 public constant OPERATOR = keccak256("OPERATOR");
    uint256 public counter;

    constructor(address admin) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _setRoleAdmin(OPERATOR, DEFAULT_ADMIN_ROLE);
    }

    function bump() external onlyRole(OPERATOR) {
        counter++;
    }
}

contract AccessControlRolesTest is Test {
    Target t;
    address admin = address(0xA);
    address op = address(0x0b);
    address mallory = address(0xBAD);

    bytes32 OPERATOR_ROLE;
    bytes32 ADMIN_ROLE;

    function setUp() public {
        t = new Target(admin);
        OPERATOR_ROLE = t.OPERATOR();
        ADMIN_ROLE = t.DEFAULT_ADMIN_ROLE();
    }

    function test_AdminCanGrant() public {
        vm.prank(admin);
        t.grantRole(OPERATOR_ROLE, op);
        assertTrue(t.hasRole(OPERATOR_ROLE, op));
    }

    function test_OperatorCanAct() public {
        vm.prank(admin);
        t.grantRole(OPERATOR_ROLE, op);
        vm.prank(op);
        t.bump();
        assertEq(t.counter(), 1);
    }

    function test_MalloryCannotGrant() public {
        vm.expectRevert(
            abi.encodeWithSelector(
                AccessControlRoles.MissingRole.selector, ADMIN_ROLE, mallory
            )
        );
        vm.prank(mallory);
        t.grantRole(OPERATOR_ROLE, mallory);
    }

    function test_RenounceOnlySelf() public {
        vm.prank(admin);
        t.grantRole(OPERATOR_ROLE, op);
        vm.prank(op);
        t.renounceRole(OPERATOR_ROLE);
        assertFalse(t.hasRole(OPERATOR_ROLE, op));
    }

    function test_RevokeByAdmin() public {
        vm.prank(admin);
        t.grantRole(OPERATOR_ROLE, op);
        vm.prank(admin);
        t.revokeRole(OPERATOR_ROLE, op);
        assertFalse(t.hasRole(OPERATOR_ROLE, op));
    }
}
