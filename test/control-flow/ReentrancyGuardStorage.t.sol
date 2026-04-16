// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ReentrancyGuardStorage} from "smc-templates/control-flow/ReentrancyGuardStorage.sol";

contract Vault is ReentrancyGuardStorage {
    mapping(address => uint256) public balanceOf;

    function deposit() external payable {
        balanceOf[msg.sender] += msg.value;
    }

    function withdraw() external nonReentrant {
        uint256 bal = balanceOf[msg.sender];
        require(bal > 0, "no balance");
        (bool ok,) = msg.sender.call{value: bal}("");
        require(ok);
        balanceOf[msg.sender] = 0;
    }
}

contract Attacker {
    Vault v;
    uint256 depth;
    constructor(Vault _v) payable { v = _v; }
    function attack() external payable {
        v.deposit{value: msg.value}();
        v.withdraw();
    }
    receive() external payable {
        depth++;
        if (depth < 2) v.withdraw();
    }
}

contract ReentrancyGuardStorageTest is Test {
    Vault v;
    function setUp() public { v = new Vault(); vm.deal(address(this), 10 ether); }

    function test_HappyPath() public {
        v.deposit{value: 1 ether}();
        v.withdraw();
        assertEq(v.balanceOf(address(this)), 0);
    }

    function test_ReentrancyReverts() public {
        Attacker a = new Attacker{value: 2 ether}(v);
        vm.deal(address(a), 2 ether);
        vm.expectRevert();
        a.attack{value: 1 ether}();
    }

    receive() external payable {}
}
