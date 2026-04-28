#!/usr/bin/env bash
# measure-gas.sh — produce a deterministic gas snapshot for the library and
# diff it against a baseline if one exists.
#
# Usage:
#   scripts/measure-gas.sh                # write .gas-snapshot if none exists
#   scripts/measure-gas.sh --check        # exit non-zero if gas regressed > THRESHOLD
#
# Used by the (manually triggered) gas-benchmarks CI workflow.

set -euo pipefail

cd "$(dirname "$0")/.."

THRESHOLD_PCT="${THRESHOLD_PCT:-5}"
SNAPSHOT_FILE=".gas-snapshot"
NEW_FILE=".gas-snapshot.new"

forge snapshot --snap "$NEW_FILE" >/dev/null

if [[ "${1:-}" == "--check" ]]; then
  if [[ ! -f "$SNAPSHOT_FILE" ]]; then
    echo "no baseline at $SNAPSHOT_FILE; run measure-gas.sh first" >&2
    exit 2
  fi

  forge snapshot --diff "$SNAPSHOT_FILE" --tolerance "$THRESHOLD_PCT" \
    > .gas-diff.txt || diff_status=$?
  cat .gas-diff.txt
  exit "${diff_status:-0}"
fi

mv "$NEW_FILE" "$SNAPSHOT_FILE"
echo "gas snapshot written to $SNAPSHOT_FILE"
