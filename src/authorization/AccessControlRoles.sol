// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       AccessControlRoles
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Multi-role access control.
/// @dev         Roles are `bytes32` keys; accounts can hold any number of roles.
///              Each role has an admin role which may grant/revoke it. The default
///              admin role (`DEFAULT_ADMIN_ROLE`, value `0x00`) is self-managing —
///              members of it can grant/revoke it.
///
///              No enumeration is provided (we do not maintain per-role member
///              lists) to keep gas and storage predictable; use events to
///              reconstruct the member set off-chain.
/// @custom:class       B
/// @custom:swc         SWC-105
/// @custom:stride      Elevation of Privilege
/// @custom:invariant   only an admin of role R can grant or revoke R; renounce is self-only
/// @custom:limitation  no on-chain enumeration; reconstruct member set via events
/// @custom:gas         ~4_800 gas per role check on cold slot, ~2_100 on warm
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract AccessControlRoles {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    struct RoleData {
        mapping(address => bool) members;
        bytes32 adminRole;
    }

    mapping(bytes32 => RoleData) private _roles;

    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdmin, bytes32 indexed newAdmin);

    error MissingRole(bytes32 role, address account);

    modifier onlyRole(bytes32 role) {
        if (!hasRole(role, msg.sender)) revert MissingRole(role, msg.sender);
        _;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role].members[account];
    }

    function getRoleAdmin(bytes32 role) public view returns (bytes32) {
        return _roles[role].adminRole;
    }

    function grantRole(bytes32 role, address account) public virtual {
        bytes32 admin = _roles[role].adminRole;
        if (!hasRole(admin, msg.sender)) revert MissingRole(admin, msg.sender);
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) public virtual {
        bytes32 admin = _roles[role].adminRole;
        if (!hasRole(admin, msg.sender)) revert MissingRole(admin, msg.sender);
        _revokeRole(role, account);
    }

    /// @notice Renounce a role held by the caller. Cannot be used to revoke
    ///         roles from other accounts.
    function renounceRole(bytes32 role) public virtual {
        _revokeRole(role, msg.sender);
    }

    // --- internal ---

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal {
        bytes32 prev = _roles[role].adminRole;
        _roles[role].adminRole = adminRole;
        emit RoleAdminChanged(role, prev, adminRole);
    }

    function _grantRole(bytes32 role, address account) internal {
        if (!_roles[role].members[account]) {
            _roles[role].members[account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {
        if (_roles[role].members[account]) {
            _roles[role].members[account] = false;
            emit RoleRevoked(role, account, msg.sender);
        }
    }
}
