// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {CheckedLowLevelCall} from "smc-templates/control-flow/CheckedLowLevelCall.sol";

/// @notice Generic forwarder that delegates a low-level call and bubbles
///         the callee's revert reason verbatim instead of swallowing it.
contract ExampleForwarder {
    using CheckedLowLevelCall for address;

    event Forwarded(address indexed target, bytes4 indexed selector);

    function forward(address target, bytes calldata data) external payable returns (bytes memory) {
        bytes memory ret = target.callChecked(msg.value, data);
        bytes4 sel;
        if (data.length >= 4) {
            assembly {
                sel := calldataload(data.offset)
            }
        }
        emit Forwarded(target, sel);
        return ret;
    }

    function readChecked(address target, bytes calldata data) external view returns (bytes memory) {
        return target.staticCallChecked(data);
    }
}
