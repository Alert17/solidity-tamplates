// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, StdInvariant} from "forge-std/Test.sol";
import {ReentrancyGuardTransient} from "smc-templates/control-flow/ReentrancyGuardTransient.sol";

contract _GuardHandle is ReentrancyGuardTransient {
    uint256 public hits;

    function exposed_isGuarded() external view returns (bool) {
        return _isReentrantGuarded();
    }

    function ping() external nonReentrant {
        hits++;
    }
}

/// @notice Invariant: outside any in-progress nonReentrant call, the transient
///         guard slot is always observed cleared. Section 4.6.3, item 4.
contract ReentrancyGuardTransientInvariants is StdInvariant, Test {
    _GuardHandle internal target;

    function setUp() public {
        target = new _GuardHandle();
        targetContract(address(target));
    }

    function invariant_GuardCleared() public view {
        assertFalse(target.exposed_isGuarded());
    }
}
