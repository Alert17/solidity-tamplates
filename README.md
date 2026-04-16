# smart-contract-templates

Copy-paste security templates for EVM smart contracts. Zero external dependencies.

## Design principles

1. **Copy-paste, not import.** Each template is a self-contained file intended to be copied directly into your project's `src/` tree. No npm install, no `lib/` submodule, no remappings.
2. **Zero external dependencies.** Templates reference only other files in this library or the Solidity standard library. No OpenZeppelin, no Solmate, no Solady imports.
3. **Five artifacts per template.** Each template ships with: implementation (`.sol`), Foundry tests (`.t.sol`), integration example (`.example.sol`), short `README.md`, and a machine-readable constraints card (`card.yaml`).
4. **Auditability over convenience.** We prefer readable code that an external auditor can review in isolation, over maximally-generic abstractions with deep inheritance.
5. **Modern Solidity (≥0.8.24).** Templates use EIP-1153 transient storage, custom errors, and `assembly ("memory-safe")` where justified.

## Taxonomy

Templates are grouped by the class of attack they defend against:

| Class                  | Folder                | Count |
|------------------------|-----------------------|-------|
| A. Control flow        | `src/control-flow/`   | 3     |
| B. Authorization       | `src/authorization/`  | 4     |
| C. Economics           | `src/economics/`      | 4     |
| D. Availability        | `src/availability/`   | 3     |
| Utilities              | `src/utils/`          | 1     |

See [`compatibility.yaml`](./compatibility.yaml) for the composition matrix.

## Quick start

```bash
# install Foundry: https://book.getfoundry.sh/getting-started/installation
forge install      # no-op, there are no external libs
forge build
forge test -vvv
```

To pull a template into your own project, either copy the file manually or use the CLI:

```bash
npx @smc-templates/cli list
npx @smc-templates/cli add reentrancy-guard-transient
npx @smc-templates/cli check
```

## Templates

### Control flow

- `ReentrancyGuardTransient` — reentrancy protection via EIP-1153 transient storage (gas ≈ 100 per call).
- `ReentrancyGuardStorage` — classical SLOAD/SSTORE guard for chains without EIP-1153.
- `CheckedLowLevelCall` — wrapper around `.call` that reverts on failure and surfaces the child revert reason.

### Authorization

- `OwnableTwoStep` — single-owner access control with two-step transfer (pending → claim).
- `AccessControlRoles` — multi-role access control (no enumeration, no OpenZeppelin dependency).
- `EIP712Signatures` — EIP-712 typed data signing helper with domain separator and typed message helpers.
- `NonceGuard` — monotonic and per-signer nonce tracking for replay protection.

### Economics

- `CommitReveal` — two-phase commit/reveal to blunt sandwich MEV on order-flow contracts.
- `OracleReaderTWAP` — Uniswap V3 TWAP reader with staleness window and deviation breaker.
- `OracleReaderChainlink` — Chainlink aggregator reader with heartbeat / min-answer / max-answer checks.
- `FlashLoanGuard` — intra-transaction invariant guard for flash-loan abuse.

### Availability

- `PullPayment` — pull-based payout ledger; drops the DoS surface of push payments.
- `BoundedLoop` — helpers that forbid unbounded iteration over untrusted storage arrays.
- `EscapeHatch` — pause / emergency-withdraw primitive with deadman switch.

### Utils

- `SafeCastChecked` — checked numeric downcasts (`toUint128`, `toInt128`, `toUint96`, …) with custom errors.

## Testing

Every template ships with a Foundry test file targeting both positive and negative (attack-path) scenarios. Run `forge test --gas-report` to reproduce the gas numbers from the thesis.

## Status

Pre-release (2026-04). Templates have been run through Slither (0 High/Medium), Mythril, and Echidna (500k+ calls). No external audit yet — use at your own risk.

## License

MIT — see [`LICENSE`](./LICENSE).
