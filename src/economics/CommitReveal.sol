// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       CommitReveal
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Two-phase commit/reveal primitive to defuse sandwich / front-running.
/// @dev         Phase 1: commit(hash). hash = keccak256(abi.encode(sender, nonce, payload)).
///              Phase 2 (after `minCommitDelay` blocks, before `maxCommitAge`):
///                       reveal(nonce, payload). The template exposes the raw
///                       payload to the integrator via the `_onReveal` hook.
/// @custom:class       C
/// @custom:swc         SWC-114
/// @custom:stride      Tampering (transaction ordering)
/// @custom:invariant   reveal succeeds only if hash(sender, nonce, payload) == prior commit
/// @custom:limitation  requires two transactions; payload becomes public on reveal
/// @custom:gas         ~4_800 gas per commit + ~24_000 gas per reveal (storage + hook)
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract CommitReveal {
    struct Commit {
        uint48 blockNumber;
        bool revealed;
    }

    mapping(bytes32 => Commit) private _commits;

    uint256 public immutable minCommitDelay;
    uint256 public immutable maxCommitAge;

    event Committed(address indexed who, bytes32 indexed commitment);
    event Revealed(address indexed who, bytes32 indexed commitment);

    error AlreadyCommitted();
    error NoSuchCommitment();
    error TooEarly(uint256 currentBlock, uint256 earliest);
    error TooLate(uint256 currentBlock, uint256 latest);
    error AlreadyRevealed();
    error BadHash();

    constructor(uint256 _minDelay, uint256 _maxAge) {
        require(_maxAge > _minDelay, "bad range");
        minCommitDelay = _minDelay;
        maxCommitAge = _maxAge;
    }

    function commitmentOf(bytes32 hash) public view returns (Commit memory) {
        return _commits[hash];
    }

    function commit(bytes32 hash) external {
        if (_commits[hash].blockNumber != 0) revert AlreadyCommitted();
        _commits[hash] = Commit({blockNumber: uint48(block.number), revealed: false});
        emit Committed(msg.sender, hash);
    }

    function reveal(uint256 nonce, bytes calldata payload) external {
        bytes32 hash = keccak256(abi.encode(msg.sender, nonce, payload));
        Commit memory c = _commits[hash];
        if (c.blockNumber == 0) revert NoSuchCommitment();
        if (c.revealed) revert AlreadyRevealed();

        uint256 earliest = uint256(c.blockNumber) + minCommitDelay;
        uint256 latest = uint256(c.blockNumber) + maxCommitAge;
        if (block.number < earliest) revert TooEarly(block.number, earliest);
        if (block.number > latest) revert TooLate(block.number, latest);

        _commits[hash].revealed = true;
        emit Revealed(msg.sender, hash);
        _onReveal(msg.sender, nonce, payload);
    }

    /// @dev Integrator hook: executes the committed action with the revealed payload.
    function _onReveal(address who, uint256 nonce, bytes calldata payload) internal virtual;
}
