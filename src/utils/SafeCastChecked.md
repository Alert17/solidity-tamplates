# SafeCastChecked

**Class:** Utility
**EVM:** any
**Related SWC:** SWC-101 (Integer over/underflow) — adjacent; explicit casts are a known 0.8.x gap that arithmetic checks do not cover.

## What it protects against

Silent truncation on explicit numeric downcasts. In Solidity 0.8.x, `uint128(x)` will truncate — *not* revert — when `x > type(uint128).max`. This library wraps every common downcast in a check that reverts with `Overflow()` or `Underflow()`.

## How to use

```solidity
import {SafeCastChecked} from "./security/SafeCastChecked.sol";

contract Accounting {
    using SafeCastChecked for uint256;
    using SafeCastChecked for int256;

    function packBalance(uint256 raw) external pure returns (uint128) {
        return raw.toUint128(); // reverts if raw > 2^128 - 1
    }
}
```

## What it does not protect against

- Not a replacement for unit-level overflow checks around arithmetic — 0.8.x already inserts those for arithmetic operations. This is specifically for the *explicit cast* escape hatch.
- Does not catch bugs where you want to clamp rather than revert. If you need saturating casts, write your own (and document the intent; saturation is usually an economic choice, not a safety one).

## Notes

- All helpers are `internal pure` and inline-friendly. Using them costs the same as the manual check.
- Provided for all common widths (8..240 for unsigned, 8..248 for signed) plus cross-sign `toInt256(uint256)` / `toUint256(int256)`.
