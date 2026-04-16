// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuardTransient} from "smc-templates/control-flow/ReentrancyGuardTransient.sol";

/// @notice Minimal ETH vault demonstrating the intended integration shape.
///         In production you would also apply checks-effects-interactions
///         (zeroing the balance before the external call). The guard is a
///         defence-in-depth layer for the cases where CEI is infeasible.
contract ExampleVault is ReentrancyGuardTransient {
    mapping(address => uint256) public balanceOf;

    event Deposited(address indexed who, uint256 amount);
    event Withdrawn(address indexed who, uint256 amount);

    function deposit() external payable {
        balanceOf[msg.sender] += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    function withdraw(uint256 amount) external nonReentrant {
        uint256 bal = balanceOf[msg.sender];
        require(bal >= amount, "insufficient");
        balanceOf[msg.sender] = bal - amount;
        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "send failed");
        emit Withdrawn(msg.sender, amount);
    }
}
