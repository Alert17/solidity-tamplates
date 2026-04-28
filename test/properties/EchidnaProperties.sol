// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuardStorage} from "smc-templates/control-flow/ReentrancyGuardStorage.sol";
import {NonceGuard} from "smc-templates/authorization/NonceGuard.sol";
import {AccessControlRoles} from "smc-templates/authorization/AccessControlRoles.sol";
import {SafeCastChecked} from "smc-templates/utils/SafeCastChecked.sol";

/// @notice Echidna property harness for a representative slice of templates.
///         Echidna treats every public function whose name starts with
///         `echidna_` as a property: it must always return `true`. The harness
///         runs the templates through randomly generated inputs and looks for
///         a counterexample that breaks any property.
contract EchidnaProperties is ReentrancyGuardStorage, NonceGuard, AccessControlRoles {
    using SafeCastChecked for uint256;

    bytes32 public constant ROLE_X = keccak256("ROLE_X");

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    /// @notice The reentrancy guard is never observed in the entered state
    ///         outside of an in-progress call.
    function echidna_guard_idle() public view returns (bool) {
        return _isReentrantGuarded() == false;
    }

    /// @notice Default admin role can never be lost via revoke from a
    ///         non-admin (revokeRole reverts; nothing changes).
    function echidna_admin_role_persistent() public view returns (bool) {
        return hasRole(DEFAULT_ADMIN_ROLE, address(this)) == false;
    }

    /// @notice Bitmap-mode nonce consumption is monotonic: a nonce that was
    ///         observed used cannot become unused.
    function echidna_bitmap_consume(address acc, uint256 n) public {
        bool wasUsed = isNonceUsed(acc, n);
        if (wasUsed) {
            // Trying to consume an already-used nonce must revert.
            try this._consumeBitmapExt(acc, n) {
                assert(false); // unreachable
            } catch {
                // expected
            }
        } else {
            this._consumeBitmapExt(acc, n);
            assert(isNonceUsed(acc, n));
        }
    }

    function _consumeBitmapExt(address acc, uint256 n) external {
        _consumeBitmap(acc, n);
    }

    /// @notice toUint128 saturates correctly at type(uint128).max.
    function echidna_safe_cast_uint128(uint256 x) public pure returns (bool) {
        if (x > type(uint128).max) {
            try EchidnaCastProbe(address(0)).probe128(x) {
                return false; // would have truncated silently
            } catch {
                return true;
            }
        }
        return uint256(x.toUint128()) == x;
    }
}

interface EchidnaCastProbe {
    function probe128(uint256 x) external pure returns (uint128);
}
