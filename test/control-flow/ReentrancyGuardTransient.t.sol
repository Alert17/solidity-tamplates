// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ReentrancyGuardTransient} from "smc-templates/control-flow/ReentrancyGuardTransient.sol";

/// @dev Minimal victim that inherits the guard and exposes a withdraw that
///      calls the caller back before state is finalized.
contract GuardedVault is ReentrancyGuardTransient {
    mapping(address => uint256) public balanceOf;

    function deposit() external payable {
        balanceOf[msg.sender] += msg.value;
    }

    function withdraw() external nonReentrant {
        uint256 bal = balanceOf[msg.sender];
        require(bal > 0, "no balance");
        (bool ok,) = msg.sender.call{value: bal}("");
        require(ok, "send failed");
        balanceOf[msg.sender] = 0;
    }

    // Second guarded entry to test cross-function reentrancy.
    function adminWithdraw(address to, uint256 amount) external nonReentrant {
        (bool ok,) = to.call{value: amount}("");
        require(ok, "send failed");
    }

    function isGuarded() external view returns (bool) {
        return _isReentrantGuarded();
    }
}

/// @dev Classical reentrant attacker.
contract Attacker {
    GuardedVault public target;
    uint256 public depth;

    constructor(GuardedVault _t) payable {
        target = _t;
    }

    function attack() external payable {
        target.deposit{value: msg.value}();
        target.withdraw();
    }

    receive() external payable {
        depth += 1;
        if (depth < 3) {
            target.withdraw();
        }
    }
}

/// @dev Attacker that tries cross-function reentrancy (calls adminWithdraw
///      while withdraw() is in flight).
contract CrossFnAttacker {
    GuardedVault public target;

    constructor(GuardedVault _t) payable {
        target = _t;
    }

    function attack() external payable {
        target.deposit{value: msg.value}();
        target.withdraw();
    }

    receive() external payable {
        // Cross-function reentrancy: the guard must revert this call. We do
        // not swallow the revert so that it bubbles up through the outer
        // withdraw() and makes the transaction fail, which is the behaviour
        // expected of a correctly guarded contract.
        target.adminWithdraw(address(this), 1);
    }
}

contract ReentrancyGuardTransientTest is Test {
    GuardedVault vault;

    function setUp() public {
        vault = new GuardedVault();
        vm.deal(address(this), 10 ether);
    }

    function test_BaselineWithdrawWorks() public {
        vault.deposit{value: 1 ether}();
        uint256 before = address(this).balance;
        vault.withdraw();
        assertEq(address(this).balance, before + 1 ether);
        assertEq(vault.balanceOf(address(this)), 0);
    }

    function test_DirectReentrancyReverts() public {
        Attacker a = new Attacker{value: 2 ether}(vault);
        // Fund the vault so the attacker could in principle drain more
        // than it deposited if the guard were missing.
        vm.deal(address(a), 2 ether);
        vm.expectRevert(); // inner call reverts ReentrantCall(), outer bubbles
        a.attack{value: 1 ether}();
    }

    function test_CrossFunctionReentrancyReverts() public {
        CrossFnAttacker a = new CrossFnAttacker{value: 2 ether}(vault);
        vm.deal(address(a), 2 ether);
        vm.expectRevert();
        a.attack{value: 1 ether}();
    }

    function test_GuardClearedBetweenTransactions() public {
        // Deposit + withdraw twice in separate txs: must succeed both times.
        vault.deposit{value: 1 ether}();
        vault.withdraw();
        vault.deposit{value: 1 ether}();
        vault.withdraw();
        assertEq(vault.balanceOf(address(this)), 0);
    }

    function test_GuardIsFalseOutsideCall() public view {
        assertFalse(vault.isGuarded());
    }

    function test_GasCostApprox() public {
        vault.deposit{value: 1 ether}();
        uint256 gasBefore = gasleft();
        vault.withdraw();
        uint256 used = gasBefore - gasleft();
        // Generous upper bound; a canonical OpenZeppelin storage guard would
        // push this into the ~25k–30k range for the overhead alone.
        emit log_named_uint("withdraw gas", used);
        assertLt(used, 50_000);
    }

    receive() external payable {}
}
