// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, StdInvariant} from "forge-std/Test.sol";
import {CommitReveal} from "smc-templates/economics/CommitReveal.sol";

contract _CR is CommitReveal {
    uint256 public revealed;
    constructor() CommitReveal(1, 256) {}
    function _onReveal(address, uint256, bytes calldata) internal override {
        revealed++;
    }
}

contract _CRHandler is Test {
    _CR public cr;
    uint256 public commits;
    bytes32 public lastHash;
    uint256 public lastNonce;
    bytes public lastPayload;
    uint256 public commitBlock;
    bool public hasOpen;

    constructor(_CR _cr) {
        cr = _cr;
    }

    function commit(uint256 nonce, bytes memory payload) external {
        if (hasOpen) return;
        bytes32 h = keccak256(abi.encode(address(this), nonce, payload));
        try cr.commit(h) {
            lastHash = h;
            lastNonce = nonce;
            lastPayload = payload;
            commitBlock = block.number;
            hasOpen = true;
            commits++;
        } catch {}
    }

    function tryReveal() external {
        if (!hasOpen) return;
        if (block.number < commitBlock + 1) {
            vm.roll(commitBlock + 2);
        }
        try cr.reveal(lastNonce, lastPayload) {
            hasOpen = false;
        } catch {}
    }

    function tryRevealAgain() external {
        // Must always revert when called for an already-revealed commit.
        if (hasOpen) return;
        try cr.reveal(lastNonce, lastPayload) {
            // a successful second reveal of the same hash would break the invariant
        } catch {}
    }
}

/// @notice Invariant: the number of successful reveals never exceeds the
///         number of accepted commits — each (sender, nonce, payload) triple
///         is consumed at most once. Section 4.6.3, item 3.
contract CommitRevealInvariants is StdInvariant, Test {
    _CR internal cr;
    _CRHandler internal h;

    function setUp() public {
        cr = new _CR();
        h = new _CRHandler(cr);
        targetContract(address(h));
    }

    function invariant_AtMostOneRevealPerCommit() public view {
        assertLe(cr.revealed(), h.commits());
    }
}
