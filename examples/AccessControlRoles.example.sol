// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AccessControlRoles} from "smc-templates/authorization/AccessControlRoles.sol";

/// @notice Example of role-based access control with two distinct roles
///         (treasurer + auditor) above a single admin.
contract ExampleVaultRoles is AccessControlRoles {
    bytes32 public constant TREASURER_ROLE = keccak256("TREASURER_ROLE");
    bytes32 public constant AUDITOR_ROLE = keccak256("AUDITOR_ROLE");

    event Disbursed(address indexed to, uint256 amount);
    event AuditNoted(address indexed by, string note);

    constructor(address admin) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(TREASURER_ROLE, admin);
        // The default admin role manages every other role.
    }

    receive() external payable {}

    function disburse(address to, uint256 amount) external onlyRole(TREASURER_ROLE) {
        (bool ok,) = to.call{value: amount}("");
        require(ok, "disburse failed");
        emit Disbursed(to, amount);
    }

    function note(string calldata text) external onlyRole(AUDITOR_ROLE) {
        emit AuditNoted(msg.sender, text);
    }
}
