// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EscapeHatch} from "smc-templates/availability/EscapeHatch.sol";

contract Hatched is EscapeHatch {
    address public owner;
    uint256 public counter;

    constructor(address o) EscapeHatch(7 days) { owner = o; }

    function _authorizePause() internal view override {
        if (msg.sender != owner) revert NotAuthorized();
    }

    function bump() external whenNotPaused { counter++; }
}

contract EscapeHatchTest is Test {
    Hatched h;
    address owner = address(0x0);

    function setUp() public { owner = address(0xA); h = new Hatched(owner); }

    function test_PauseBlocksCalls() public {
        h.bump();
        vm.prank(owner); h.pause();
        vm.expectRevert(EscapeHatch.Paused.selector);
        h.bump();
    }

    function test_OnlyAuthorizedCanPause() public {
        vm.prank(address(0xBAD));
        vm.expectRevert(EscapeHatch.NotAuthorized.selector);
        h.pause();
    }

    function test_DeadmanAfterInterval() public {
        vm.warp(block.timestamp + 8 days);
        h.enterEmergencyViaDeadman();
        assertTrue(h.emergency());
    }

    function test_DeadmanBeforeIntervalReverts() public {
        vm.expectRevert();
        h.enterEmergencyViaDeadman();
    }

    function test_HeartbeatResetsDeadman() public {
        vm.warp(block.timestamp + 6 days);
        vm.prank(owner); h.heartbeat();
        vm.warp(block.timestamp + 2 days); // 8 total, but heartbeat was 2 days ago
        vm.expectRevert();
        h.enterEmergencyViaDeadman();
    }
}
