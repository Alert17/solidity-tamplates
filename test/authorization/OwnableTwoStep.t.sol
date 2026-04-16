// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {OwnableTwoStep} from "smc-templates/authorization/OwnableTwoStep.sol";

contract Owned is OwnableTwoStep {
    uint256 public value;
    constructor(address o) OwnableTwoStep(o) {}
    function setValue(uint256 v) external onlyOwner {
        value = v;
    }
}

contract OwnableTwoStepTest is Test {
    Owned owned;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address mallory = address(0xBAD);

    function setUp() public {
        owned = new Owned(alice);
    }

    function test_InitialOwnerSet() public view {
        assertEq(owned.owner(), alice);
        assertEq(owned.pendingOwner(), address(0));
    }

    function test_RevertOnZeroInitialOwner() public {
        vm.expectRevert(OwnableTwoStep.ZeroAddress.selector);
        new Owned(address(0));
    }

    function test_NonOwnerCannotCall() public {
        vm.prank(mallory);
        vm.expectRevert(abi.encodeWithSelector(OwnableTwoStep.NotOwner.selector, mallory));
        owned.setValue(1);
    }

    function test_TransferRequiresAccept() public {
        vm.prank(alice);
        owned.transferOwnership(bob);

        assertEq(owned.owner(), alice, "owner unchanged until accept");
        assertEq(owned.pendingOwner(), bob);

        // Alice can still call onlyOwner
        vm.prank(alice);
        owned.setValue(42);
        assertEq(owned.value(), 42);

        // Bob accepts
        vm.prank(bob);
        owned.acceptOwnership();

        assertEq(owned.owner(), bob);
        assertEq(owned.pendingOwner(), address(0));
    }

    function test_OnlyPendingCanAccept() public {
        vm.prank(alice);
        owned.transferOwnership(bob);
        vm.prank(mallory);
        vm.expectRevert(abi.encodeWithSelector(OwnableTwoStep.NotPendingOwner.selector, mallory));
        owned.acceptOwnership();
    }

    function test_TransferToZeroReverts() public {
        vm.prank(alice);
        vm.expectRevert(OwnableTwoStep.ZeroAddress.selector);
        owned.transferOwnership(address(0));
    }

    function test_RenounceTakesTwoCalls() public {
        // Single-step renounce must be impossible.
        vm.prank(alice);
        vm.expectRevert(OwnableTwoStep.RenounceNotArmed.selector);
        owned.renounceOwnership();

        // Arm, then actually renounce.
        vm.prank(alice);
        owned.armRenounce();
        assertTrue(owned.renounceArmed());

        vm.prank(alice);
        owned.renounceOwnership();
        assertEq(owned.owner(), address(0));
        assertFalse(owned.renounceArmed());
    }

    function test_DisarmRenounce() public {
        vm.prank(alice);
        owned.armRenounce();
        vm.prank(alice);
        owned.disarmRenounce();
        assertFalse(owned.renounceArmed());

        vm.prank(alice);
        vm.expectRevert(OwnableTwoStep.RenounceNotArmed.selector);
        owned.renounceOwnership();
    }

    function test_TransferDisarmsPendingRenounce() public {
        vm.prank(alice);
        owned.armRenounce();
        assertTrue(owned.renounceArmed());

        vm.prank(alice);
        owned.transferOwnership(bob);

        assertFalse(owned.renounceArmed());
    }

    function test_RenouncedOwnerCannotCall() public {
        vm.prank(alice);
        owned.armRenounce();
        vm.prank(alice);
        owned.renounceOwnership();

        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(OwnableTwoStep.NotOwner.selector, alice));
        owned.setValue(1);
    }
}
