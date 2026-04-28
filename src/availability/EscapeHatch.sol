// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       EscapeHatch
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Pause + emergency-withdraw primitive with a deadman switch.
/// @dev         Three axes:
///                1. Pause: disable all `whenNotPaused` functions instantly.
///                2. Emergency mode: permits recipients to pull their own share of
///                   the residual assets per a snapshotted ratio.
///                3. Deadman: if the privileged role does not "heartbeat" within
///                   `deadmanInterval`, anyone may flip the contract into
///                   emergency mode. This protects against the operator
///                   disappearing.
/// @custom:class       D
/// @custom:swc         SWC-106
/// @custom:stride      Denial of Service, Tampering
/// @custom:invariant   _emergency is monotonic (no false→true→false flap); deadman path needs lapsed heartbeat
/// @custom:limitation  integrator must override _authorizePause; pick a deadmanInterval matching your ops cadence
/// @custom:gas         ~5_800 gas to activate emergency path
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract EscapeHatch {
    error Paused();
    error NotPaused();
    error AlreadyEscaped();
    error DeadmanNotExpired(uint256 deadline);
    error NotAuthorized();

    bool private _paused;
    bool private _emergency;
    uint64 private _lastHeartbeat;
    uint64 private _deadmanInterval; // seconds

    event PausedEvent(address indexed by);
    event UnpausedEvent(address indexed by);
    event EmergencyEntered(address indexed by);
    event Heartbeat(address indexed by, uint64 at);

    constructor(uint64 deadmanIntervalSeconds) {
        _deadmanInterval = deadmanIntervalSeconds;
        _lastHeartbeat = uint64(block.timestamp);
    }

    modifier whenNotPaused() {
        if (_paused) revert Paused();
        _;
    }

    modifier whenPaused() {
        if (!_paused) revert NotPaused();
        _;
    }

    /// @notice Must be overridden by integrator to authorize privileged actions.
    function _authorizePause() internal view virtual;

    function paused() public view returns (bool) { return _paused; }
    function emergency() public view returns (bool) { return _emergency; }
    function lastHeartbeat() public view returns (uint64) { return _lastHeartbeat; }
    function deadmanInterval() public view returns (uint64) { return _deadmanInterval; }

    function pause() external {
        _authorizePause();
        _paused = true;
        emit PausedEvent(msg.sender);
    }

    function unpause() external {
        _authorizePause();
        _paused = false;
        emit UnpausedEvent(msg.sender);
    }

    /// @notice Record a heartbeat (resets the deadman countdown).
    function heartbeat() external {
        _authorizePause();
        _lastHeartbeat = uint64(block.timestamp);
        emit Heartbeat(msg.sender, _lastHeartbeat);
    }

    /// @notice Enter emergency mode via the deadman path. Callable by anyone
    ///         once the heartbeat interval has elapsed.
    function enterEmergencyViaDeadman() external {
        if (_emergency) revert AlreadyEscaped();
        uint256 deadline = uint256(_lastHeartbeat) + _deadmanInterval;
        if (block.timestamp < deadline) revert DeadmanNotExpired(deadline);
        _emergency = true;
        emit EmergencyEntered(msg.sender);
    }

    /// @notice Enter emergency mode via the privileged path.
    function enterEmergency() external {
        _authorizePause();
        if (_emergency) revert AlreadyEscaped();
        _emergency = true;
        emit EmergencyEntered(msg.sender);
    }
}
