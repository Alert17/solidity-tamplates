// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       NonceGuard
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Per-account nonce tracking with two modes:
///                1. monotonic — next expected nonce equals lastUsed + 1;
///                2. bitmap    — any unused nonce in [0..2^256) is consumable.
///              The monotonic mode is cheaper and matches EIP-2612. The bitmap
///              mode supports parallel signatures (useful for meta-tx relayers).
/// @dev         Storage is separated into two mappings so the integrator picks
///              one mode per contract and compiles away the other.
/// @custom:class       B
/// @custom:swc         SWC-121
/// @custom:stride      Spoofing, Repudiation
/// @custom:invariant   each (account, nonce) tuple is consumed at most once
/// @custom:limitation  bitmap mode trades one SSTORE per 256 nonces for parallelism
/// @custom:gas         ~2_100 gas per consume (warm SSTORE)
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract NonceGuard {
    // Monotonic: expected = lastUsed[account] + 1. Starts at 1, so nonce 0 is never valid.
    mapping(address => uint256) private _nonces;

    // Bitmap: bit `b` of slot `w` for account `a` maps to nonce `w * 256 + b`.
    mapping(address => mapping(uint256 => uint256)) private _bitmap;

    error NonceUsed(address account, uint256 nonce);
    error NonceOutOfOrder(address account, uint256 expected, uint256 got);

    // ---------------- monotonic ----------------

    function nonceOf(address account) public view returns (uint256) {
        return _nonces[account];
    }

    /// @notice Consume the next monotonic nonce for `account`.
    function _consumeMonotonic(address account, uint256 nonce) internal {
        uint256 expected = _nonces[account] + 1;
        if (nonce != expected) revert NonceOutOfOrder(account, expected, nonce);
        _nonces[account] = nonce;
    }

    // ---------------- bitmap ----------------

    function isNonceUsed(address account, uint256 nonce) public view returns (bool) {
        uint256 word = nonce >> 8;
        uint256 bit = nonce & 0xff;
        return (_bitmap[account][word] & (1 << bit)) != 0;
    }

    function _consumeBitmap(address account, uint256 nonce) internal {
        uint256 word = nonce >> 8;
        uint256 bit = nonce & 0xff;
        uint256 mask = 1 << bit;
        uint256 slot = _bitmap[account][word];
        if (slot & mask != 0) revert NonceUsed(account, nonce);
        _bitmap[account][word] = slot | mask;
    }
}
