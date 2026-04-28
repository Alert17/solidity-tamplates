// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       ReentrancyGuardStorage
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Classical SSTORE/SLOAD reentrancy guard for chains without
///              EIP-1153 transient storage.
/// @dev         Uses the 1 / 2 flag pattern to avoid paying the full cold-SSTORE
///              price on every guarded call: the slot never goes back to zero
///              within the contract's lifetime, so transitions are 2↔1 (warm
///              SSTORE, ~2900 gas) rather than 0↔1 (cold SSTORE, 20000 gas).
/// @custom:class       A
/// @custom:swc         SWC-107
/// @custom:stride      Tampering
/// @custom:invariant   _status in {_NOT_ENTERED, _ENTERED} for the contract lifetime
/// @custom:limitation  ~5000 gas per entry; pre-Cancun fallback for ReentrancyGuardTransient
/// @custom:gas         ~5000 gas per nonReentrant entry (warm SSTORE)
/// @custom:license     MIT
/// @custom:version     1.0.0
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
