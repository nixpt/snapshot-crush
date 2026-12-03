# snapshot.crush

Golden-file (approval) testing for Crush, the fourth leg next to
[crush-test](../crush-test)'s assertions, properties and benchmarks. A test
renders its output, the snapshot is a text file checked in beside it, and a
mismatch returns a unified diff of stored vs actual — built with
[diff.crush](../diff-crush).

Unlike `crush_test` itself this library needs the filesystem sandbox, so it is
opt-in: run the program with `--fs --fs-root <project>`.

```crush
import snapshot
import crush_test { assert_true }

let snap = snapshot.snapshot_new("tests/snapshots")
let out = render_something()
let r = snapshot.snapshot_check(snap, "cron list basic", out)
assert_true(r.ok, r["diff"])      // the patch is the failure message
```

## Approving

Nothing is written unless you ask:

- `snapshot_approve(snap, name, text)` for one case — always writes.
- `snapshot_configure(snap, {"approve": true})` for a whole run — a missing
  file is created (`status: "created"`) and a different one rewritten
  (`status: "updated"`), both returning `ok`.

A run without approval is read-only: `status` is `"match"`, `"missing"` (with a
hint naming the file) or `"mismatch"` (with a patch from stored to actual), and
`ok` is false for the last two. The stored file is never modified by a failing
check.

```crush
// e.g. driven by your runner: ./run-tests.sh --update
let approve = len(sys.args()) > 0 && sys.args()[0] == "--update"
snapshot.snapshot_configure(snap, {"approve": approve})
```

## API

| function | returns |
|---|---|
| `snapshot_new(dir)` | a store: `{dir, ext: ".txt", approve: false}` |
| `snapshot_configure(snap, settings)` | the same store with `"ext"` / `"approve"` merged |
| `snapshot_slug(name)` | `"Cron: list/basic!"` → `"cron-list-basic"` |
| `snapshot_path(snap, name)` | `tests/snapshots/cron-list-basic.txt` |
| `snapshot_exists(snap, name)` | true/false |
| `snapshot_read(snap, name)` | `{ok, text, error}` |
| `snapshot_write(snap, name, text)` | `{ok, path, error}` — creates `dir` if missing |
| `snapshot_approve(snap, name, text)` | same as `snapshot_write` |
| `snapshot_remove(snap, name)` | `{ok, path, error}`, quiet when already gone |
| `snapshot_check(snap, name, text)` | `{ok, status, path, diff, error}` |

Comparison is byte-exact — trailing newlines matter, and an empty string is a
valid snapshot. Snapshot names are slugged to `[a-z0-9-]` with runs of `-`
collapsed: that keeps a name from escaping `dir`, and `""` or `"..."` becomes
`"snapshot"`. Two names that differ only in punctuation (`"a b"` and `"a_b"`)
share a file, so keep names distinct after slugging.

## `snap` — snapshots from shell suites

`examples/snap` is a [facet](../facet) CLI for tests written in bash: it checks
or approves a file of captured output. Paths are relative to the directory you
run it from (the sandbox root).

```sh
cd examples/snap
UPDATE_SNAPSHOTS=1 ./run.sh check snapshots "cron list" out.txt  # create/rewrite
./run.sh check snapshots "cron list" out.txt                     # match, or diff + exit 1
./run.sh approve snapshots "cron list" out.txt                   # always write
./tests.sh                                                       # CLI smoke tests
```

Exit status: 0 ok, 1 mismatch or missing, 2 bad arguments.
[`diff-cli`](../diff-crush/examples/diff-cli) uses it: its `tests.sh` snapshots
each command's output into `snapshots/`, and `UPDATE_SNAPSHOTS=1 ./tests.sh`
re-approves after an intentional change.

## Tests and style

```sh
./run-tests.sh                 # 8 unit suites + 2 property tests
./scripts/style.sh             # polish: fmt --check + lint
./scripts/style.sh --fix       # rewrite with `polish fmt`
crush-pkg check                # 34 functions (with diff), fs capabilities
```

`run-tests.sh` roots the sandbox at the project, cleans `tests/.snap-tmp`
before and after the run, and looks for `diff.crush` in `../diff-crush`
(`DIFF_DIR=`) and `crush_test.crush` in `../crush-test/src`
(`CRUSH_TEST_DIR=`).

### A note on the capability audit

`crush-pkg check` prints "declares `fs.read`, which the program never uses" for
the five capabilities. That is an inference gap, not dead policy: for a library
entry that imports a dependency, the checker reports no capabilities at all
(it works for a program with `main`, and for libraries without imports).
`check` still passes, and the grants are genuinely required — the library does
nothing without `--fs`.

## License

Licensed under either of [MIT](LICENSE-MIT) or [Apache License 2.0](LICENSE-APACHE) at
your option.
