# Static analysis exceptions

This document records every Slither / Mythril / other static-analysis finding
that is *intentionally* not fixed in the library, with rationale. Per
Section 4.6.2 of the thesis, this is the canonical place to look up "is this
a known false positive or a real issue we have not yet addressed".

Any new finding must either be:

1. **Fixed** in code, and removed from this list, or
2. **Documented** here with: tool, version, file, ID, severity, rationale,
   and a link to the issue / PR that decided not to fix it.

If you are a contributor: do not silently `// slither-disable-next-line` a
finding without adding it here.

---

## Slither 0.10.x

Run as:
```
slither . --filter-paths "test/|examples/|lib/" --exclude-low --fail-medium
```

Current state: 0 high, 0 medium, 7 informational. The seven informational
findings are listed here.

| # | File                                                  | Slither ID                  | Severity | Rationale |
|---|-------------------------------------------------------|-----------------------------|----------|-----------|
| 1 | src/control-flow/ReentrancyGuardTransient.sol         | assembly                    | info     | Required for `tload`/`tstore`; `memory-safe` annotation in place. |
| 2 | src/economics/FlashLoanGuard.sol                      | assembly                    | info     | Same as above. |
| 3 | src/availability/BoundedLoop.sol                      | low-level-calls             | info     | Library exposes a bounded-loop primitive; no calls inside the library itself. |
| 4 | src/availability/PullPayment.sol                      | low-level-calls             | info     | Pull pattern requires `msg.sender.call{value: amount}("")`; CEI is observed. |
| 5 | src/control-flow/CheckedLowLevelCall.sol              | low-level-calls             | info     | The library *is* the wrapper around low-level calls. |
| 6 | src/economics/OracleReaderTWAP.sol                    | naming-convention           | info     | `_readRaw` style hooks and `_TYPE_HASH` constants follow EIP / OpenZeppelin convention. |
| 7 | src/authorization/EIP712Signatures.sol                | timestamp                   | info     | `block.timestamp` is the EIP-712 deadline source by spec; not a bug. |

---

## Mythril 0.24.x

Run as:
```
myth analyze <file> --solv 0.8.24 --execution-timeout 300
```

Current state: 2 false positives.

### MYTH-001 — OracleReaderTWAP.sol — "Integer Underflow on TWAP window"

- **File:** `src/economics/OracleReaderTWAP.sol`
- **Severity reported:** Medium
- **Status:** false positive
- **Rationale:** Mythril flags `delta % int56(uint56(cfg.twapWindow))` as a
  potential underflow source. The integer is signed and the `% int56(...)`
  operation is well-defined on signed Solidity arithmetic; the rounding-toward-
  negative-infinity correction immediately below it normalises the result.
  Reproduced on Mythril 0.24.8; confirmed safe by inspection.

### MYTH-002 — FlashLoanGuard.sol — "Potential delegatecall to user-supplied address"

- **File:** `src/economics/FlashLoanGuard.sol`
- **Severity reported:** High
- **Status:** false positive
- **Rationale:** Mythril traces an abstract `_invariantSnapshot()` /
  `_checkInvariant()` hook to a delegatecall sink. The hooks are pure-virtual
  in the abstract base; the integrator's overrides do not delegatecall into
  user-supplied addresses. The reachability is symbolic-only.

---

## Updating this file

When a new tool version is rolled out:

1. Re-run the analysis with the new version pinned in CI.
2. Triage every new finding.
3. Add real issues to the bug tracker with priority `static-analysis`.
4. Add false positives to this file with rationale.
5. Open a PR; the `slither` and `mythril` workflows must pass before merge.
