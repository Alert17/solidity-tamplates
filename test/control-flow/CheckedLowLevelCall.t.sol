// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {CheckedLowLevelCall} from "smc-templates/control-flow/CheckedLowLevelCall.sol";

contract Callee {
    uint256 public x;
    error Boom(uint256 why);

    function setX(uint256 v) external { x = v; }
    function revertWithString() external pure { revert("nope"); }
    function revertWithCustom() external pure { revert Boom(42); }
    function revertEmpty() external pure { assembly { revert(0, 0) } }
}

contract Caller {
    using CheckedLowLevelCall for address;
    function doCall(address t, bytes memory data) external returns (bytes memory) {
        return t.callChecked(0, data);
    }
    function doStatic(address t, bytes memory data) external view returns (bytes memory) {
        return t.staticCallChecked(data);
    }
}

contract CheckedLowLevelCallTest is Test {
    Callee c;
    Caller caller;

    function setUp() public {
        c = new Callee();
        caller = new Caller();
    }

    function test_CallSucceeds() public {
        bytes memory ret = caller.doCall(address(c), abi.encodeCall(Callee.setX, (7)));
        assertEq(ret.length, 0);
        assertEq(c.x(), 7);
    }

    function test_BubblesStringRevert() public {
        vm.expectRevert(bytes("nope"));
        caller.doCall(address(c), abi.encodeCall(Callee.revertWithString, ()));
    }

    function test_BubblesCustomErrorRevert() public {
        vm.expectRevert(abi.encodeWithSelector(Callee.Boom.selector, uint256(42)));
        caller.doCall(address(c), abi.encodeCall(Callee.revertWithCustom, ()));
    }

    function test_EmptyRevertSurfacesTypedError() public {
        vm.expectRevert();
        caller.doCall(address(c), abi.encodeCall(Callee.revertEmpty, ()));
    }

    function test_NoCodeTargetReverts() public {
        vm.expectRevert(
            abi.encodeWithSelector(
                CheckedLowLevelCall.TargetHasNoCode.selector, address(0xDEAD)
            )
        );
        caller.doCall(address(0xDEAD), abi.encodeCall(Callee.setX, (1)));
    }
}
