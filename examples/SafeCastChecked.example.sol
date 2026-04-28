// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {SafeCastChecked} from "smc-templates/utils/SafeCastChecked.sol";

/// @notice Order book that packs (price, qty) into a single storage slot.
///         Demonstrates the checked downcasts that prevent silent truncation
///         when caller-controlled amounts exceed the packed-field width.
contract ExampleOrderBook {
    using SafeCastChecked for uint256;

    struct Order {
        uint128 priceWei;
        uint128 qty;
    }

    Order[] public orders;

    event OrderPlaced(uint256 indexed id, uint128 priceWei, uint128 qty);

    function placeOrder(uint256 priceWei, uint256 qty) external returns (uint256 id) {
        // Both casts revert on overflow rather than truncating.
        Order memory o = Order({priceWei: priceWei.toUint128(), qty: qty.toUint128()});
        orders.push(o);
        id = orders.length - 1;
        emit OrderPlaced(id, o.priceWei, o.qty);
    }
}
