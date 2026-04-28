// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       PullPayment
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Pull-based payout ledger. Callers credit recipients; recipients
///              pull their own funds. Eliminates the DoS surface of push payments
///              (a single failing recipient blocking a whole batch) and the
///              reentrancy surface that comes with push.
/// @dev         Integration:
///                1. Inherit this contract in the contract that collects funds.
///                2. Instead of `recipient.call{value: amount}("")`, call
///                   `_credit(recipient, amount)` while holding the funds.
///                3. Expose a public `claimPayout()` (or rely on the one provided
///                   here) so recipients can pull their balance.
/// @custom:class       D
/// @custom:swc         SWC-113, SWC-128
/// @custom:stride      Denial of Service
/// @custom:invariant   address(this).balance >= totalCredits()
/// @custom:limitation  recipients must initiate withdrawal; dust may accumulate
/// @custom:gas         +1 SSTORE per credit; +1 external call per claim
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract PullPayment {
    /// @dev Credited but not-yet-withdrawn balances.
    mapping(address => uint256) private _credits;

    /// @dev Sum of _credits. Invariant: address(this).balance >= _totalCredits.
    uint256 private _totalCredits;

    event Credited(address indexed to, uint256 amount);
    event Claimed(address indexed who, uint256 amount);

    error ZeroAddress();
    error ZeroAmount();
    error NothingToClaim();
    error ClaimFailed();

    // ---------------- views ----------------

    function creditOf(address who) public view returns (uint256) {
        return _credits[who];
    }

    function totalCredits() public view returns (uint256) {
        return _totalCredits;
    }

    // ---------------- internal ----------------

    /// @notice Record `amount` as owed to `to`. The caller is responsible
    ///         for ensuring this contract actually holds the underlying ETH.
    function _credit(address to, uint256 amount) internal {
        if (to == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroAmount();
        _credits[to] += amount;
        _totalCredits += amount;
        emit Credited(to, amount);
    }

    // ---------------- external ----------------

    /// @notice Pull all outstanding credits for `msg.sender`.
    /// @dev    Checks-effects-interactions is observed: balances are cleared
    ///         before the external call. Reentrancy into `claimPayout` is
    ///         therefore harmless (the second entry finds a zero balance).
    function claimPayout() public virtual returns (uint256 amount) {
        amount = _credits[msg.sender];
        if (amount == 0) revert NothingToClaim();
        _credits[msg.sender] = 0;
        _totalCredits -= amount;
        (bool ok,) = msg.sender.call{value: amount}("");
        if (!ok) revert ClaimFailed();
        emit Claimed(msg.sender, amount);
    }

    /// @notice Pull credits on behalf of `who` and forward to `who`.
    ///         Useful for relayers / gas-sponsored claims. The recipient
    ///         receives the funds either way, so no signature is required.
    function claimPayoutFor(address who) public virtual returns (uint256 amount) {
        amount = _credits[who];
        if (amount == 0) revert NothingToClaim();
        _credits[who] = 0;
        _totalCredits -= amount;
        (bool ok,) = who.call{value: amount}("");
        if (!ok) revert ClaimFailed();
        emit Claimed(who, amount);
    }
}
