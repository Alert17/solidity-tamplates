// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {NonceGuard} from "smc-templates/authorization/NonceGuard.sol";

contract Monotonic is NonceGuard {
    function consume(uint256 n) external { _consumeMonotonic(msg.sender, n); }
}
contract Bitmap is NonceGuard {
    function consume(uint256 n) external { _consumeBitmap(msg.sender, n); }
}

contract NonceGuardTest is Test {
    Monotonic m;
    Bitmap b;
    address u = address(0xAA);

    function setUp() public { m = new Monotonic(); b = new Bitmap(); }

    function test_MonotonicSequence() public {
        vm.startPrank(u);
        m.consume(1);
        m.consume(2);
        m.consume(3);
        vm.stopPrank();
        assertEq(m.nonceOf(u), 3);
    }

    function test_MonotonicOutOfOrderReverts() public {
        vm.prank(u);
        vm.expectRevert(abi.encodeWithSelector(NonceGuard.NonceOutOfOrder.selector, u, 1, 2));
        m.consume(2);
    }

    function test_BitmapAnyOrder() public {
        vm.startPrank(u);
        b.consume(42);
        b.consume(3);
        b.consume(1023);
        vm.stopPrank();
        assertTrue(b.isNonceUsed(u, 42));
        assertTrue(b.isNonceUsed(u, 3));
        assertTrue(b.isNonceUsed(u, 1023));
        assertFalse(b.isNonceUsed(u, 5));
    }

    function test_BitmapDoubleConsumeReverts() public {
        vm.prank(u);
        b.consume(7);
        vm.prank(u);
        vm.expectRevert(abi.encodeWithSelector(NonceGuard.NonceUsed.selector, u, uint256(7)));
        b.consume(7);
    }
}
