// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       OwnableTwoStep
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Single-owner access control with two-step transfer.
/// @dev         The `transferOwnership(newOwner)` call sets a *pending* owner;
///              ownership is only actually transferred when `newOwner` calls
///              `acceptOwnership()`. This prevents accidental transfers to
///              malformed addresses, contracts that cannot receive, or to EOAs
///              for which the private key is typed wrong.
///
///              `renounceOwnership()` is intentionally gated behind the same
///              two-step flow: it first arms a `renounceArmed` flag, then a second
///              call actually renounces. This prevents the canonical one-call
///              `renounceOwnership()` footgun that has caused multiple production
///              incidents.
/// @custom:class       B
/// @custom:swc         SWC-105, SWC-118
/// @custom:stride      Elevation of Privilege, Spoofing
/// @custom:invariant   _owner does not change instantaneously; transfer requires acceptance
/// @custom:limitation  pendingOwner must be an EOA or a contract that can issue transactions
/// @custom:gas         +1 SSTORE vs single-step transfer (~22_100 one-time)
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract OwnableTwoStep {
    address private _owner;
    address private _pendingOwner;
    bool private _renounceArmed;

    event OwnershipTransferStarted(address indexed from, address indexed to);
    event OwnershipTransferred(address indexed from, address indexed to);
    event RenounceArmed(address indexed by);
    event RenounceDisarmed(address indexed by);

    error NotOwner(address caller);
    error NotPendingOwner(address caller);
    error ZeroAddress();
    error RenounceNotArmed();

    constructor(address initialOwner) {
        if (initialOwner == address(0)) revert ZeroAddress();
        _owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);
    }

    modifier onlyOwner() {
        if (msg.sender != _owner) revert NotOwner(msg.sender);
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function pendingOwner() public view virtual returns (address) {
        return _pendingOwner;
    }

    function renounceArmed() public view virtual returns (bool) {
        return _renounceArmed;
    }

    /// @notice Start ownership transfer. `newOwner` must call
    ///         `acceptOwnership` to complete the transfer.
    function transferOwnership(address newOwner) public virtual onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        _pendingOwner = newOwner;
        // Calling transferOwnership disarms any pending renounce.
        if (_renounceArmed) {
            _renounceArmed = false;
            emit RenounceDisarmed(msg.sender);
        }
        emit OwnershipTransferStarted(_owner, newOwner);
    }

    /// @notice Complete the ownership transfer. Callable only by pendingOwner.
    function acceptOwnership() public virtual {
        address pending = _pendingOwner;
        if (msg.sender != pending) revert NotPendingOwner(msg.sender);
        address previous = _owner;
        _owner = pending;
        delete _pendingOwner;
        emit OwnershipTransferred(previous, pending);
    }

    /// @notice First half of renounce: arms the flag.
    function armRenounce() public virtual onlyOwner {
        _renounceArmed = true;
        delete _pendingOwner;
        emit RenounceArmed(msg.sender);
    }

    /// @notice Cancel an armed renounce.
    function disarmRenounce() public virtual onlyOwner {
        if (!_renounceArmed) revert RenounceNotArmed();
        _renounceArmed = false;
        emit RenounceDisarmed(msg.sender);
    }

    /// @notice Second half of renounce: must be called after `armRenounce`.
    ///         After this call, all `onlyOwner` functions are permanently
    ///         locked.
    function renounceOwnership() public virtual onlyOwner {
        if (!_renounceArmed) revert RenounceNotArmed();
        address previous = _owner;
        _owner = address(0);
        _renounceArmed = false;
        emit OwnershipTransferred(previous, address(0));
    }
}
