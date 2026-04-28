// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title       CheckedLowLevelCall
/// @author      Zakusilov M.A., NTU «KhPI», 2026
/// @notice      Helpers for `.call` / `.staticcall` / `.delegatecall` that revert
///              on failure and surface the callee's revert data.
/// @dev         Naked `.call` is a common footgun: the returned `success` bool is
///              easy to forget, and when a call *does* revert the caller typically
///              wants the inner reason bubbled up rather than swallowed into a
///              generic "call failed". Returned data is preserved verbatim.
/// @custom:class       A
/// @custom:swc         SWC-104
/// @custom:stride      Tampering, Repudiation
/// @custom:invariant   no successful return path swallows a callee revert
/// @custom:limitation  the integrator must still reason about what the callee may do
/// @custom:gas         ~180 gas overhead vs. naked .call (extcodesize + branch)
/// @custom:license     MIT
/// @custom:version     1.0.0
library CheckedLowLevelCall {
    error CallFailed(address target, bytes4 selector);
    error StaticCallFailed(address target, bytes4 selector);
    error DelegateCallFailed(address target, bytes4 selector);
    error TargetHasNoCode(address target);

    function callChecked(address target, uint256 value, bytes memory data)
        internal
        returns (bytes memory)
    {
        if (target.code.length == 0 && data.length > 0) revert TargetHasNoCode(target);
        (bool ok, bytes memory ret) = target.call{value: value}(data);
        if (!ok) _bubble(ret, CallFailed.selector, target, _selector(data));
        return ret;
    }

    function staticCallChecked(address target, bytes memory data)
        internal
        view
        returns (bytes memory)
    {
        if (target.code.length == 0) revert TargetHasNoCode(target);
        (bool ok, bytes memory ret) = target.staticcall(data);
        if (!ok) _bubble(ret, StaticCallFailed.selector, target, _selector(data));
        return ret;
    }

    function delegateCallChecked(address target, bytes memory data)
        internal
        returns (bytes memory)
    {
        if (target.code.length == 0) revert TargetHasNoCode(target);
        (bool ok, bytes memory ret) = target.delegatecall(data);
        if (!ok) _bubble(ret, DelegateCallFailed.selector, target, _selector(data));
        return ret;
    }

    function _selector(bytes memory data) private pure returns (bytes4 sel) {
        if (data.length < 4) return bytes4(0);
        assembly {
            sel := mload(add(data, 0x20))
        }
    }

    function _bubble(bytes memory ret, bytes4 fallbackErr, address target, bytes4 sel) private pure {
        // If the callee provided revert data, bubble it verbatim so the
        // integrator sees the real reason.
        if (ret.length > 0) {
            assembly {
                revert(add(ret, 0x20), mload(ret))
            }
        }
        // Otherwise surface our own typed error.
        assembly {
            let fmp := mload(0x40)
            mstore(fmp, fallbackErr)
            mstore(add(fmp, 0x04), target)
            mstore(add(fmp, 0x24), sel)
            revert(fmp, 0x44)
        }
    }
}
