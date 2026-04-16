# Security policy

## Scope

This repository ships security *templates*: small, self-contained Solidity snippets meant to be copy-pasted into user projects. The templates themselves are the security-relevant surface of this repo.

## Reporting a vulnerability

If you believe a template contains a vulnerability, or a user who follows the template's documented integration pattern ends up exposed, please report it privately to:

- Email: `security+smc-templates@zakusilov.dev`
- GPG: see `KEYS.txt` (to be added)

Please include:

1. The template name (e.g. `ReentrancyGuardTransient`) and the commit hash.
2. A minimal reproduction — ideally a Foundry test that fails.
3. Your impact assessment (loss of funds / DoS / authorization bypass / etc).

## Disclosure timeline

- **T+0:** Report received. Acknowledgement within 72 hours.
- **T+14 days:** Patch branch prepared; coordinated fix with downstream users who have opted into the advisory list.
- **T+30 days or coordinated date:** Public advisory with CVSS score, fix commit, and migration notes.

Because templates are copy-pasted rather than imported, users who integrated a template will not get the fix automatically. The public advisory includes a `forge script` migration where feasible, plus a copy-paste diff.

## Non-goals

- **Not an audit.** The authors are not a formal audit firm. Templates are provided as starting points; consumers are responsible for their own audits.
- **No warranty.** See `LICENSE`.

## Hall of fame

Security researchers who report valid issues will be listed here (with consent).
