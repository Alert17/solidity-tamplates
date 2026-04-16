// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title  ReentrancyGuardStorage
/// @notice Classical SSTORE/SLOAD reentrancy guard for chains without
///         EIP-1153 transient storage.
/// @dev    Uses the 1 / 2 flag pattern to avoid paying the full cold-SSTORE
///         price on every guarded call: the slot never goes back to zero
///         within the contract's lifetime, so transitions are 2↔1 (warm
///         SSTORE, ~2900 gas) rather than 0↔1 (cold SSTORE, 20000 gas).
abstract contract ReentrancyGuardStorage {
    uint256 private _status;

    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;

    error ReentrantCall();

    constructor() {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        if (_status == _ENTERED) revert ReentrantCall();
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }

    function _isReentrantGuarded() internal view returns (bool) {
        return _status == _ENTERED;
    }
}
