#!/usr/bin/env bash
# Smoke tests for the snap CLI: exact output per case, the exit status of a
# failed check, and approval through UPDATE_SNAPSHOTS=1.
set -uo pipefail
cd "$(dirname "$0")"

WORK=".snap-work"
rm -rf "$WORK"
mkdir -p "$WORK"
trap 'rm -rf "$WORK"' EXIT

printf 'hello\n' > "$WORK/a.txt"
printf 'hello\nthere\n' > "$WORK/b.txt"

failed=0

check() {
    local want="$1"
    local want_status="$2"
    shift 2
    local got
    got=$("$@" 2>&1)
    local status=$?
    if [ "$got" != "$want" ] || [ "$status" -ne "$want_status" ]; then
        printf 'FAIL %s\n  got:  %s (exit %s)\n  want: %s (exit %s)\n' "$*" "$got" "$status" "$want" "$want_status"
        failed=1
    else
        printf 'ok   %s\n' "$*"
    fi
}

check "missing $WORK/snaps/greeting.txt" 1 ./run.sh check "$WORK/snaps" "greeting" "$WORK/a.txt"
check "approved $WORK/snaps/greeting.txt" 0 ./run.sh approve "$WORK/snaps" "greeting" "$WORK/a.txt"
check "match $WORK/snaps/greeting.txt" 0 ./run.sh check "$WORK/snaps" "greeting" "$WORK/a.txt"

# A changed file prints the patch and exits 1.
out=$(./run.sh check "$WORK/snaps" "greeting" "$WORK/b.txt" 2>&1)
status=$?
if [ "$status" -eq 1 ] && [[ "$out" == *"+there"* ]] && [[ "$out" == *"mismatch $WORK/snaps/greeting.txt"* ]]; then
    echo "ok   changed output prints a diff and exits 1"
else
    printf 'FAIL changed output: exit %s, output %s\n' "$status" "$out"
    failed=1
fi

check "updated $WORK/snaps/greeting.txt" 0 env UPDATE_SNAPSHOTS=1 ./run.sh check "$WORK/snaps" "greeting" "$WORK/b.txt"
check "match $WORK/snaps/greeting.txt" 0 ./run.sh check "$WORK/snaps" "greeting" "$WORK/b.txt"

# A missing input file is a bad argument (exit 2).
if ./run.sh check "$WORK/snaps" "greeting" "$WORK/nope.txt" >/dev/null 2>&1; then
    echo "FAIL missing input exited 0"
    failed=1
else
    status=$?
    if [ "$status" -eq 2 ]; then
        echo "ok   missing input exits 2"
    else
        echo "FAIL missing input exits $status, want 2"
        failed=1
    fi
fi

if [ "$failed" -ne 0 ]; then
    exit 1
fi
echo "all snap-cli tests passed"
