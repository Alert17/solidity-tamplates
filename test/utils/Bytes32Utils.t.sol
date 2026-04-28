// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {Bytes32Utils} from "smc-templates/utils/Bytes32Utils.sol";

contract Bytes32UtilsTest is Test {
    using Bytes32Utils for bytes32;
    using Bytes32Utils for address;

    function test_namespacedSlot_DistinctForDistinctNamespaces() public pure {
        bytes32 a = Bytes32Utils.namespacedSlot("reentrancy.transient");
        bytes32 b = Bytes32Utils.namespacedSlot("flashloan.guard.snapshot");
        assertTrue(a != b);
    }

    function test_namespacedSlot_DeterministicForSameNamespace() public pure {
        bytes32 a = Bytes32Utils.namespacedSlot("x");
        bytes32 b = Bytes32Utils.namespacedSlot("x");
        assertEq(a, b);
    }

    function test_AddressRoundtrip() public pure {
        address original = address(0xc0fFee0000000000000000000000000000DECaFe);
        bytes32 packed = Bytes32Utils.fromAddress(original);
        address back = Bytes32Utils.toAddress(packed);
        assertEq(back, original);
    }

    function testFuzz_AddressRoundtrip(address a) public pure {
        assertEq(Bytes32Utils.toAddress(Bytes32Utils.fromAddress(a)), a);
    }

    function test_isZero() public pure {
        assertTrue(Bytes32Utils.isZero(bytes32(0)));
        assertFalse(Bytes32Utils.isZero(bytes32(uint256(1))));
    }
}
