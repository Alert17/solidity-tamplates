// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       EIP712Signatures
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Minimal EIP-712 domain separator + `_hashTypedData` helper.
/// @dev         The domain separator is cached at deployment and re-derived if
///              the chainid changes (L2 hard fork, cross-chain migration).
///              Does not prescribe any specific typed struct — the integrator
///              computes the struct hash and passes it to `_hashTypedData`.
/// @custom:class       B
/// @custom:swc         SWC-121, SWC-122
/// @custom:stride      Spoofing, Repudiation
/// @custom:invariant   ecrecover never returns address(0); domainSeparator is chainId-bound
/// @custom:limitation  replay protection requires the integrator to combine with NonceGuard
/// @custom:gas         ~3_200 gas per verify (immutable domain separator path)
/// @custom:license     MIT
/// @custom:version     1.0.0
abstract contract EIP712Signatures {
    // keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)")
    bytes32 private constant _TYPE_HASH =
        0x8b73c3c69bb8fe3d512ecc4cf759cc79239f7b179b0ffacaa9a75d522b39400f;

    bytes32 private immutable _CACHED_DOMAIN_SEPARATOR;
    uint256 private immutable _CACHED_CHAIN_ID;

    bytes32 private immutable _HASHED_NAME;
    bytes32 private immutable _HASHED_VERSION;

    error InvalidSignatureLength();
    error InvalidSignatureS();
    error InvalidSignerZero();

    constructor(string memory name, string memory version) {
        bytes32 nameHash = keccak256(bytes(name));
        bytes32 versionHash = keccak256(bytes(version));
        _HASHED_NAME = nameHash;
        _HASHED_VERSION = versionHash;
        _CACHED_CHAIN_ID = block.chainid;
        _CACHED_DOMAIN_SEPARATOR = _buildDomainSeparator(nameHash, versionHash);
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        if (block.chainid == _CACHED_CHAIN_ID) return _CACHED_DOMAIN_SEPARATOR;
        return _buildDomainSeparator(_HASHED_NAME, _HASHED_VERSION);
    }

    function _buildDomainSeparator(bytes32 nameHash, bytes32 versionHash)
        private
        view
        returns (bytes32)
    {
        return keccak256(abi.encode(_TYPE_HASH, nameHash, versionHash, block.chainid, address(this)));
    }

    /// @notice Produce the EIP-712 digest for a typed-struct hash.
    function _hashTypedData(bytes32 structHash) internal view returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash));
    }

    /// @notice ecrecover wrapper that rejects signatures that are malformed
    ///         or that would recover to address(0).
    function _recover(bytes32 digest, bytes calldata signature) internal pure returns (address) {
        if (signature.length != 65) revert InvalidSignatureLength();
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := calldataload(signature.offset)
            s := calldataload(add(signature.offset, 0x20))
            v := byte(0, calldataload(add(signature.offset, 0x40)))
        }
        // EIP-2 low-s check
        if (uint256(s) > 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0) {
            revert InvalidSignatureS();
        }
        address signer = ecrecover(digest, v, r, s);
        if (signer == address(0)) revert InvalidSignerZero();
        return signer;
    }

    /// @notice Domain separator exposed for off-chain signers.
    function DOMAIN_SEPARATOR() external view returns (bytes32) {
        return _domainSeparatorV4();
    }
}
