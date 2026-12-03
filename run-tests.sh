#!/usr/bin/env bash
# Runs every tests/test_*.crush as a crush-test suite. `-L src` finds
# snapshot.crush, the second `-L` finds diff.crush and CRUSH_TEST_DIR (default
# ../crush-test/src) finds crush_test.crush. The suites write snapshots under
# tests/.snap-tmp, so the sandbox is rooted at the project and the directory is
# cleaned before and after the run.
set -uo pipefail
cd "$(dirname "$0")"

DIFF_DIR="${DIFF_DIR:-../diff-crush}"
CRUSH_TEST_DIR="${CRUSH_TEST_DIR:-../crush-test/src}"
for f in "$DIFF_DIR/src/diff.crush" "$CRUSH_TEST_DIR/crush_test.crush"; do
    [ -f "$f" ] || { echo "run-tests: missing $f (set DIFF_DIR=, CRUSH_TEST_DIR=)" >&2; exit 1; }
done

rm -rf tests/.snap-tmp
failed=0
for test in tests/test_*.crush; do
    if ! output=$(crush run -L src -L "$DIFF_DIR/src" -L "$CRUSH_TEST_DIR" --fs --fs-root . \
        --max-steps "${TEST_MAX_STEPS:-50000000}" "$test" 2>&1); then
        printf '%s\n%s\n' "FAILED: $test" "$output"
        failed=1
    else
        printf '%s\n' "$output"
    fi
done
rm -rf tests/.snap-tmp

if [ "$failed" -ne 0 ]; then
    exit 1
fi
echo "all snapshot.crush tests passed"
