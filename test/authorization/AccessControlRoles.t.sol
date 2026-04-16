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

    function setUp() public {
        t = new Target(admin);
    }

    function test_AdminCanGrant() public {
        vm.prank(admin);
        t.grantRole(t.OPERATOR(), op);
        assertTrue(t.hasRole(t.OPERATOR(), op));
    }

    function test_OperatorCanAct() public {
        vm.prank(admin);
        t.grantRole(t.OPERATOR(), op);
        vm.prank(op);
        t.bump();
        assertEq(t.counter(), 1);
    }

    function test_MalloryCannotGrant() public {
        vm.prank(mallory);
        vm.expectRevert(
            abi.encodeWithSelector(
                AccessControlRoles.MissingRole.selector, t.DEFAULT_ADMIN_ROLE(), mallory
            )
        );
        t.grantRole(t.OPERATOR(), mallory);
    }

    function test_RenounceOnlySelf() public {
        vm.prank(admin);
        t.grantRole(t.OPERATOR(), op);
        vm.prank(op);
        t.renounceRole(t.OPERATOR());
        assertFalse(t.hasRole(t.OPERATOR(), op));
    }

    function test_RevokeByAdmin() public {
        vm.prank(admin);
        t.grantRole(t.OPERATOR(), op);
        vm.prank(admin);
        t.revokeRole(t.OPERATOR(), op);
        assertFalse(t.hasRole(t.OPERATOR(), op));
    }
}
