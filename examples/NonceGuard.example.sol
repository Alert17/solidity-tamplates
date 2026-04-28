// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {NonceGuard} from "smc-templates/authorization/NonceGuard.sol";

/// @notice Meta-transaction relayer that consumes a per-account bitmap nonce.
///         Uses bitmap mode so multiple signed actions per account can be
///         submitted out of order.
contract ExampleRelayer is NonceGuard {
    event Relayed(address indexed signer, uint256 indexed nonce, bytes32 dataHash);

    /// @notice Off-chain signers produce (signer, nonce, payload) tuples.
    ///         Signature verification is handled by EIP712Signatures in real
    ///         deployments; omitted here to keep the example focused.
    function relayBitmap(address signer, uint256 nonce, bytes calldata payload) external {
        _consumeBitmap(signer, nonce);
        emit Relayed(signer, nonce, keccak256(payload));
    }

    function relayMonotonic(address signer, uint256 nonce, bytes calldata payload) external {
        _consumeMonotonic(signer, nonce);
        emit Relayed(signer, nonce, keccak256(payload));
    }
}
