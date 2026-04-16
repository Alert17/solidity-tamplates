// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {PullPayment} from "smc-templates/availability/PullPayment.sol";

contract Distributor is PullPayment {
    function distribute(address[] calldata winners, uint256 amount) external payable {
        require(msg.value == amount * winners.length, "bad value");
        for (uint256 i; i < winners.length; ++i) {
            _credit(winners[i], amount);
        }
    }
}

/// @dev Recipient that rejects ETH. Under a push model this would brick the
///      whole batch; under pull it only harms itself.
contract Reverter {
    receive() external payable {
        revert("no thanks");
    }
}

contract PullPaymentTest is Test {
    Distributor d;
    address a = address(0xA11CE);
    address b = address(0xB0B);
    Reverter reverter;

    function setUp() public {
        d = new Distributor();
        reverter = new Reverter();
        vm.deal(address(this), 100 ether);
    }

    function test_CreditThenClaim() public {
        address[] memory winners = new address[](2);
        winners[0] = a;
        winners[1] = b;
        d.distribute{value: 2 ether}(winners, 1 ether);

        assertEq(d.creditOf(a), 1 ether);
        assertEq(d.creditOf(b), 1 ether);
        assertEq(d.totalCredits(), 2 ether);

        vm.prank(a);
        uint256 claimed = d.claimPayout();
        assertEq(claimed, 1 ether);
        assertEq(a.balance, 1 ether);
        assertEq(d.creditOf(a), 0);
        assertEq(d.totalCredits(), 1 ether);
    }

    function test_ReverterDoesNotBlockOthers() public {
        address[] memory winners = new address[](2);
        winners[0] = address(reverter);
        winners[1] = a;
        d.distribute{value: 2 ether}(winners, 1 ether);

        // a can still claim even though the reverter is in the list.
        vm.prank(a);
        d.claimPayout();
        assertEq(a.balance, 1 ether);

        // The reverter cannot pull because its receive() reverts.
        vm.expectRevert(PullPayment.ClaimFailed.selector);
        d.claimPayoutFor(address(reverter));
        // Credit remains intact: reverter can fix things and re-try later.
        assertEq(d.creditOf(address(reverter)), 1 ether);
    }

    function test_ClaimTwiceReverts() public {
        address[] memory winners = new address[](1);
        winners[0] = a;
        d.distribute{value: 1 ether}(winners, 1 ether);
        vm.prank(a);
        d.claimPayout();
        vm.prank(a);
        vm.expectRevert(PullPayment.NothingToClaim.selector);
        d.claimPayout();
    }

    function test_ZeroCreditReverts() public {
        vm.expectRevert(PullPayment.ZeroAddress.selector);
        address[] memory w = new address[](1);
        w[0] = address(0);
        d.distribute{value: 1 ether}(w, 1 ether);
    }

    function testFuzz_CreditSumInvariant(uint8 n, uint128 per) public {
        vm.assume(n > 0 && n < 16);
        vm.assume(per > 0 && per < 1 ether);

        address[] memory winners = new address[](n);
        for (uint256 i; i < n; ++i) {
            winners[i] = address(uint160(uint256(keccak256(abi.encode(i, per)))));
        }
        uint256 total = uint256(per) * n;
        vm.deal(address(this), total);
        d.distribute{value: total}(winners, per);
        assertEq(d.totalCredits(), total);
    }
}
