# Fuzz / invariant backlog

Section 4.6.3 of the thesis acknowledges that invariant coverage of the
library is **partial**: the four templates with formalised invariants
(`AccessControlRoles`, `OracleReaderTWAP`, `CommitReveal`,
`ReentrancyGuardTransient`) currently have invariant tests that exercise
only the common paths. Closing the gap is tracked here.

## Definitions

- **fuzz test** — a property over a single function, expressed as
  `function testFuzz_X(...)` in Foundry. Inputs are randomised per run.
- **invariant test** — a property that must hold across an arbitrary
  sequence of calls into a target contract. Expressed as
  `function invariant_X()` plus a `targetContract` registration.
- **echidna property** — a property in the
  `EchidnaProperties.sol` harness, prefixed `echidna_`.

## Coverage status

| Template                      | unit | fuzz | invariant (Foundry) | echidna |
|-------------------------------|------|------|---------------------|---------|
| ReentrancyGuardTransient      | ✓    | —    | partial             | ✓       |
| ReentrancyGuardStorage        | ✓    | —    | —                   | ✓       |
| CheckedLowLevelCall           | ✓    | —    | —                   | —       |
| OwnableTwoStep                | ✓    | —    | —                   | —       |
| AccessControlRoles            | ✓    | —    | partial             | ✓       |
| EIP712Signatures              | ✓    | —    | —                   | —       |
| NonceGuard                    | ✓    | —    | partial             | ✓       |
| CommitReveal                  | ✓    | —    | partial             | —       |
| OracleReaderTWAP              | ✓    | —    | partial             | —       |
| OracleReaderChainlink         | ✓    | —    | —                   | —       |
| FlashLoanGuard                | ✓    | —    | —                   | —       |
| PullPayment                   | ✓    | ✓    | ✓                   | —       |
| BoundedLoop                   | ✓    | —    | —                   | —       |
| EscapeHatch                   | ✓    | —    | —                   | —       |
| SafeCastChecked               | ✓    | ✓    | —                   | ✓       |
| Bytes32Utils (utils)          | ✓    | ✓    | —                   | —       |
| TimestampUtils (utils)        | ✓    | —    | —                   | —       |

`partial` means: a representative invariant is exercised but the surface is
not fully closed (e.g., `AccessControlRoles` covers the "role lifecycle"
invariant but not the cross-role admin transitions invariant).

## Outstanding work, ordered

1. **AccessControlRoles** — `invariant_admin_chain`: for any role
   `R`, the only callers that can grant or revoke `R` are members of
   `getRoleAdmin(R)`. Random call sequences should never bypass this.
2. **OracleReaderTWAP** — `invariant_deviation_bound`: the
   `MAX_DEVIATION_BPS` budget is never exceeded in returned ticks across a
   random sequence of pool re-configurations and reads.
3. **CommitReveal** — `invariant_no_replay`: a given
   `keccak256(sender, nonce, payload)` triple yields exactly one successful
   reveal, regardless of call ordering.
4. **ReentrancyGuardTransient** — `invariant_guard_clears`: the
   `_GUARD_SLOT` transient slot is `0` outside any active call frame.
5. **EIP712Signatures** — `invariant_chainid_binding`: a signature
   produced for `chainid = X` never recovers correctly under any other
   `chainid`.
6. **NonceGuard.bitmap mode** — `invariant_monotonic_consume`: a nonce
   observed used cannot become unused; bitmap state grows monotonically.
   *(Partially covered in `EchidnaProperties.echidna_bitmap_consume`.)*
7. **FlashLoanGuard** — `invariant_post_check`: any guarded entry that
   returns successfully leaves `_checkInvariant(snapshot) == true`.
8. **PullPayment** — extension of the existing fuzz: add an invariant test
   under `targetContract` that withdraws-on-credit interleavings preserve
   `address(this).balance >= totalCredits()`.

Each item maps to one Foundry invariant suite (or one echidna property)
and one PR.

## Profiles

Run defaults are in `foundry.toml`:

| Profile | fuzz runs | invariant runs × depth |
|---------|-----------|------------------------|
| default | 512       | 64 × 64                |
| ci      | 2 048     | 256 × 128              |
| lite    | 64        | (n/a)                  |

CI uses the `ci` profile; the default is fast enough for local development.
