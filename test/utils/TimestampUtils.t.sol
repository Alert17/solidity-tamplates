// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {TimestampUtils} from "smc-templates/utils/TimestampUtils.sol";

/// @dev Wrapper so library reverts cross a real call boundary and become
///      catchable by `vm.expectRevert`.
contract _TSWrap {
    function deadline(uint256 offset) external view returns (uint256) {
        return TimestampUtils.deadline(offset);
    }
}

contract TimestampUtilsTest is Test {
    _TSWrap internal w;

    function setUp() public {
        w = new _TSWrap();
    }

    function test_isExpired() public {
        uint256 d = block.timestamp + 100;
        assertFalse(TimestampUtils.isExpired(d));
        vm.warp(d + 1);
        assertTrue(TimestampUtils.isExpired(d));
    }

    function test_isReady() public {
        uint256 r = block.timestamp + 100;
        assertFalse(TimestampUtils.isReady(r));
        vm.warp(r);
        assertTrue(TimestampUtils.isReady(r));
    }

    function test_remaining_SaturatesAtZero() public {
        uint256 d = block.timestamp + 50;
        assertEq(TimestampUtils.remaining(d), 50);
        vm.warp(d + 1000);
        assertEq(TimestampUtils.remaining(d), 0);
    }

    function test_elapsed_SaturatesAtZero() public {
        uint256 r = block.timestamp + 50;
        assertEq(TimestampUtils.elapsed(r), 0);
        vm.warp(r + 30);
        assertEq(TimestampUtils.elapsed(r), 30);
    }

    function test_deadline_OverflowReverts() public {
        vm.expectRevert(TimestampUtils.Overflow.selector);
        w.deadline(type(uint256).max);
    }
}
