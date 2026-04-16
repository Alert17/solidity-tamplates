// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {CommitReveal} from "smc-templates/economics/CommitReveal.sol";

contract Order is CommitReveal {
    bytes public lastPayload;
    address public lastSender;
    uint256 public lastNonce;

    constructor() CommitReveal(3, 256) {}

    function _onReveal(address who, uint256 nonce, bytes calldata payload) internal override {
        lastSender = who;
        lastNonce = nonce;
        lastPayload = payload;
    }
}

contract CommitRevealTest is Test {
    Order o;
    address alice = address(0xA);

    function setUp() public {
        o = new Order();
    }

    function _hash(address who, uint256 nonce, bytes memory payload) internal pure returns (bytes32) {
        return keccak256(abi.encode(who, nonce, payload));
    }

    function test_HappyPath() public {
        bytes memory payload = hex"cafe";
        bytes32 h = _hash(alice, 1, payload);

        vm.prank(alice);
        o.commit(h);

        vm.roll(block.number + 5);

        vm.prank(alice);
        o.reveal(1, payload);

        assertEq(o.lastSender(), alice);
        assertEq(o.lastNonce(), 1);
        assertEq(o.lastPayload(), payload);
    }

    function test_TooEarly() public {
        bytes memory payload = hex"01";
        bytes32 h = _hash(alice, 1, payload);
        vm.prank(alice);
        o.commit(h);
        vm.roll(block.number + 1);
        vm.prank(alice);
        vm.expectRevert();
        o.reveal(1, payload);
    }

    function test_TooLate() public {
        bytes memory payload = hex"02";
        bytes32 h = _hash(alice, 1, payload);
        vm.prank(alice);
        o.commit(h);
        vm.roll(block.number + 257);
        vm.prank(alice);
        vm.expectRevert();
        o.reveal(1, payload);
    }

    function test_RevealOnlyOnce() public {
        bytes memory payload = hex"03";
        bytes32 h = _hash(alice, 1, payload);
        vm.prank(alice);
        o.commit(h);
        vm.roll(block.number + 5);
        vm.prank(alice);
        o.reveal(1, payload);
        vm.prank(alice);
        vm.expectRevert(CommitReveal.AlreadyRevealed.selector);
        o.reveal(1, payload);
    }

    function test_SenderBoundInHash() public {
        bytes memory payload = hex"04";
        bytes32 h = _hash(alice, 1, payload);
        vm.prank(alice);
        o.commit(h);
        vm.roll(block.number + 5);

        // Bob tries to steal the commit.
        address bob = address(0xB);
        vm.prank(bob);
        vm.expectRevert(CommitReveal.NoSuchCommitment.selector);
        o.reveal(1, payload);
    }
}
