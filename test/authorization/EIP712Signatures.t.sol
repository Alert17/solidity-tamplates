// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EIP712Signatures} from "smc-templates/authorization/EIP712Signatures.sol";

contract Signed is EIP712Signatures {
    // keccak256("Transfer(address from,address to,uint256 amount,uint256 nonce)")
    bytes32 public constant TRANSFER_TYPEHASH =
        keccak256("Transfer(address from,address to,uint256 amount,uint256 nonce)");

    constructor() EIP712Signatures("SmcTemplates", "1") {}

    function digestFor(address from, address to, uint256 amount, uint256 nonce)
        external
        view
        returns (bytes32)
    {
        bytes32 structHash = keccak256(abi.encode(TRANSFER_TYPEHASH, from, to, amount, nonce));
        return _hashTypedData(structHash);
    }

    function verify(address expected, bytes32 digest, bytes calldata sig) external pure returns (bool) {
        return _recover(digest, sig) == expected;
    }
}

contract EIP712SignaturesTest is Test {
    Signed s;
    uint256 alicePk = 0xA11CE;
    address alice;

    function setUp() public {
        s = new Signed();
        alice = vm.addr(alicePk);
    }

    function test_VerifyGoodSignature() public {
        bytes32 digest = s.digestFor(alice, address(0xBEEF), 1 ether, 1);
        (uint8 v, bytes32 r, bytes32 ss) = vm.sign(alicePk, digest);
        bytes memory sig = abi.encodePacked(r, ss, v);
        assertTrue(s.verify(alice, digest, sig));
    }

    function test_RejectWrongSigner() public {
        bytes32 digest = s.digestFor(alice, address(0xBEEF), 1 ether, 1);
        (uint8 v, bytes32 r, bytes32 ss) = vm.sign(alicePk, digest);
        bytes memory sig = abi.encodePacked(r, ss, v);
        assertFalse(s.verify(address(0xC0FFEE), digest, sig));
    }

    function test_RejectTamperedDigest() public {
        bytes32 digest = s.digestFor(alice, address(0xBEEF), 1 ether, 1);
        bytes32 tampered = s.digestFor(alice, address(0xBEEF), 2 ether, 1);
        (uint8 v, bytes32 r, bytes32 ss) = vm.sign(alicePk, digest);
        bytes memory sig = abi.encodePacked(r, ss, v);
        assertFalse(s.verify(alice, tampered, sig));
    }

    function test_RejectBadLength() public {
        bytes32 digest = s.digestFor(alice, address(0xBEEF), 1 ether, 1);
        bytes memory sig = new bytes(64);
        vm.expectRevert(EIP712Signatures.InvalidSignatureLength.selector);
        s.verify(alice, digest, sig);
    }

    function test_DomainSeparatorExposed() public view {
        bytes32 sep = s.DOMAIN_SEPARATOR();
        assertTrue(sep != bytes32(0));
    }
}
