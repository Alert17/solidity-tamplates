// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {SafeCastChecked} from "smc-templates/utils/SafeCastChecked.sol";

/// @dev External wrapper so that `vm.expectRevert()` sees reverts at a
///      call-frame boundary. Library `internal` calls are inlined and thus
///      cannot satisfy Foundry's cheatcode call-depth requirement.
contract CastCaller {
    function toUint128(uint256 x) external pure returns (uint128) {
        return SafeCastChecked.toUint128(x);
    }

    function toUint64(uint256 x) external pure returns (uint64) {
        return SafeCastChecked.toUint64(x);
    }

    function toInt128(int256 x) external pure returns (int128) {
        return SafeCastChecked.toInt128(x);
    }

    function toInt256(uint256 x) external pure returns (int256) {
        return SafeCastChecked.toInt256(x);
    }

    function toUint256(int256 x) external pure returns (uint256) {
        return SafeCastChecked.toUint256(x);
    }

    function toUint96(uint256 x) external pure returns (uint96) {
        return SafeCastChecked.toUint96(x);
    }

    function toInt64(int256 x) external pure returns (int64) {
        return SafeCastChecked.toInt64(x);
    }
}

contract SafeCastCheckedTest is Test {
    CastCaller caller;

    function setUp() public {
        caller = new CastCaller();
    }

    // ---- boundary values (no revert expected) ----

    function test_Uint128_Boundary() public view {
        uint256 maxU128 = type(uint128).max;
        assertEq(caller.toUint128(maxU128), uint128(maxU128));
        assertEq(caller.toUint128(0), uint128(0));
    }

    // ---- overflows / underflows ----

    function test_Uint128_Overflow() public {
        vm.expectRevert(SafeCastChecked.Overflow.selector);
        caller.toUint128(uint256(type(uint128).max) + 1);
    }

    function test_Int128_PositiveOverflow() public {
        vm.expectRevert(SafeCastChecked.Overflow.selector);
        caller.toInt128(int256(type(int128).max) + 1);
    }

    function test_Int128_NegativeUnderflow() public {
        vm.expectRevert(SafeCastChecked.Underflow.selector);
        caller.toInt128(int256(type(int128).min) - 1);
    }

    function test_ToUint256_NegativeReverts() public {
        vm.expectRevert(SafeCastChecked.Underflow.selector);
        caller.toUint256(-1);
    }

    function test_ToInt256_OverflowAtUintBoundary() public {
        // uint256 values above 2^255-1 cannot fit in int256.
        vm.expectRevert(SafeCastChecked.Overflow.selector);
        caller.toInt256(uint256(type(int256).max) + 1);
    }

    // ---- fuzz round-trips ----

    function testFuzz_Uint96Roundtrip(uint96 x) public view {
        assertEq(caller.toUint96(uint256(x)), x);
    }

    function testFuzz_Int64Roundtrip(int64 x) public view {
        assertEq(caller.toInt64(int256(x)), x);
    }

    function testFuzz_Uint64RevertsAbove(uint256 x) public {
        vm.assume(x > type(uint64).max);
        vm.expectRevert(SafeCastChecked.Overflow.selector);
        caller.toUint64(x);
    }
}
