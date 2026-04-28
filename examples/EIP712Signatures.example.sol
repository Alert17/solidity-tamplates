// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {EIP712Signatures} from "smc-templates/authorization/EIP712Signatures.sol";
import {NonceGuard} from "smc-templates/authorization/NonceGuard.sol";

/// @notice Permit-style approval that uses EIP-712 typed-data signatures
///         and pairs them with NonceGuard for replay protection.
contract ExamplePermit is EIP712Signatures, NonceGuard {
    bytes32 private constant _PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    mapping(address => mapping(address => uint256)) public allowance;

    error ExpiredDeadline();
    error WrongSigner();

    constructor() EIP712Signatures("ExamplePermit", "1") {}

    function permit(
        address owner_,
        address spender,
        uint256 value,
        uint256 nonce,
        uint256 deadline,
        bytes calldata signature
    ) external {
        if (block.timestamp > deadline) revert ExpiredDeadline();
        bytes32 structHash = keccak256(
            abi.encode(_PERMIT_TYPEHASH, owner_, spender, value, nonce, deadline)
        );
        bytes32 digest = _hashTypedData(structHash);
        if (_recover(digest, signature) != owner_) revert WrongSigner();
        _consumeMonotonic(owner_, nonce);
        allowance[owner_][spender] = value;
    }
}
