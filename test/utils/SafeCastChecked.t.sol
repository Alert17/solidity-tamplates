// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {SafeCastChecked} from "smc-templates/utils/SafeCastChecked.sol";

contract SafeCastCheckedTest is Test {
    using SafeCastChecked for uint256;
    using SafeCastChecked for int256;

    function test_Uint128_Boundary() public pure {
        uint256 maxU128 = type(uint128).max;
        assertEq(SafeCastChecked.toUint128(maxU128), uint128(maxU128));
        assertEq(SafeCastChecked.toUint128(0), uint128(0));
    }

    function test_Uint128_Overflow() public {
        vm.expectRevert(SafeCastChecked.Overflow.selector);
        SafeCastChecked.toUint128(uint256(type(uint128).max) + 1);
    }

    function test_Int128_PositiveOverflow() public {
        vm.expectRevert(SafeCastChecked.Overflow.selector);
        SafeCastChecked.toInt128(int256(type(int128).max) + 1);
    }

    function test_Int128_NegativeUnderflow() public {
        vm.expectRevert(SafeCastChecked.Underflow.selector);
        SafeCastChecked.toInt128(int256(type(int128).min) - 1);
    }

    function test_ToUint256_NegativeReverts() public {
        vm.expectRevert(SafeCastChecked.Underflow.selector);
        SafeCastChecked.toUint256(-1);
    }

    function test_ToInt256_OverflowAtUintBoundary() public {
        // uint256 values above 2^255-1 cannot fit in int256.
        vm.expectRevert(SafeCastChecked.Overflow.selector);
        SafeCastChecked.toInt256(uint256(type(int256).max) + 1);
    }

    function testFuzz_Uint96Roundtrip(uint96 x) public pure {
        assertEq(SafeCastChecked.toUint96(uint256(x)), x);
    }

    function testFuzz_Int64Roundtrip(int64 x) public pure {
        assertEq(SafeCastChecked.toInt64(int256(x)), x);
    }

    function testFuzz_Uint64RevertsAbove(uint256 x) public {
        vm.assume(x > type(uint64).max);
        vm.expectRevert(SafeCastChecked.Overflow.selector);
        SafeCastChecked.toUint64(x);
    }
}
