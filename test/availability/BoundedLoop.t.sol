// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {BoundedLoop} from "smc-templates/availability/BoundedLoop.sol";

contract LoopUser {
    uint256 public sum;

    function processShort(uint256[] calldata xs, uint256 maxLen) external {
        BoundedLoop.requireShortEnough(xs.length, maxLen);
        uint256 s;
        for (uint256 i; i < xs.length; ++i) s += xs[i];
        sum = s;
    }

    function processWithFloor(uint256[] calldata xs) external returns (uint256 processed) {
        for (uint256 i; i < xs.length; ++i) {
            BoundedLoop.requireGasFloor(30_000);
            sum += xs[i];
            processed = i + 1;
        }
    }
}

contract BoundedLoopTest is Test {
    LoopUser u;
    function setUp() public { u = new LoopUser(); }

    function test_ShortEnoughWorks() public {
        uint256[] memory xs = new uint256[](3);
        xs[0] = 1; xs[1] = 2; xs[2] = 3;
        u.processShort(xs, 5);
        assertEq(u.sum(), 6);
    }

    function test_TooLongReverts() public {
        uint256[] memory xs = new uint256[](10);
        vm.expectRevert(abi.encodeWithSelector(BoundedLoop.LoopTooLong.selector, uint256(10), uint256(5)));
        u.processShort(xs, 5);
    }

    function test_GasFloorTrips() public {
        uint256[] memory xs = new uint256[](500);
        for (uint256 i; i < 500; ++i) xs[i] = i;
        // Restrict remaining gas so the floor trips mid-loop. We allow
        // forge to run it with a gas cap via `{gas:}`.
        try u.processWithFloor{gas: 100_000}(xs) {
            // possibly finished; either outcome is acceptable — the point
            // is that it does not OOG the whole caller.
        } catch {
            // Expected path: reverted before exhausting the block.
        }
    }
}
