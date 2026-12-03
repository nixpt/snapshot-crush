#!/usr/bin/env bash
# Run the snap CLI: ./run.sh <check|approve> <dir> <name> <file>
#
# The sandbox is rooted at the directory you ran the CLI from, so every path
# argument is relative. `--env` gives the CLI UPDATE_SNAPSHOTS=1 approval mode.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
CALLER_PWD="$PWD"
ROOT="$(cd "$HERE/../.." && pwd)"
REPOS="$(cd "$ROOT/.." && pwd)"
FACET_DIR="${FACET_DIR:-$REPOS/facet}"
[ -f "$FACET_DIR/facet.crush" ] || { echo "run: no facet.crush in $FACET_DIR (set FACET_DIR=)" >&2; exit 1; }
exec "${CRUSH:-crush}" run -L "$ROOT/src" -L "$REPOS/diff-crush/src" -L "$FACET_DIR" \
    --fs --fs-root "$CALLER_PWD" --env "$HERE/main.crush" -- "$@"
