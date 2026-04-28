// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuardStorage} from "smc-templates/control-flow/ReentrancyGuardStorage.sol";

/// @notice Pre-Cancun-friendly variant of the ETH vault example. Functionally
///         identical to the transient version; uses SSTORE-based guard.
contract ExampleVaultStorage is ReentrancyGuardStorage {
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
