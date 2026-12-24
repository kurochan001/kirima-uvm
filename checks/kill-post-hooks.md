# M3 SEQ KILL-POST-HOOKS — the post hooks of a killed sequence

[日本語](kill-post-hooks.ja.md) · [Patch 0059](../patches/0059-sequence-kill-post-hooks.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.2.5.11 says that `kill` changes the state of the
sequence to `UVM_STOPPED` and executes `post_body` and `post_start`.
14.2.3.8 leaves `post_body` under the control of the `call_pre_post`
argument of `start`. UVM 2020.3.2 stops the sequence and calls neither hook
(group L017).

In the fix mode, [0059](../patches/0059-sequence-kill-post-hooks.patch)
makes a killed sequence call the hooks that it has not begun: `post_body`,
if `start` was called with `call_pre_post` 1 and the sequence had not reached
`UVM_POST_BODY`, and `post_start`, if it had not reached `UVM_POST_START`.
`kill` is a function and cannot call the two tasks. When another process
kills the sequence, the hooks run in a new process of that killer, after
`kill` returns. When the sequence kills itself, its own process ends at
once, and `start` calls the hooks before it returns. The state stays
`UVM_STOPPED` while the hooks run. The kills made by `stop_sequences`, by
the kill of a parent and by the guard of the parent process take the same
path. Without the macro the official code is compiled and each line keeps
its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_KILL_POST_HOOKS`.

In [`kill_post_hooks_controls.sv`](kill_post_hooks_controls.sv) each case
starts a sequence whose body waits 21 ns, kills it in a different way, and
prints how many times `post_body` and `post_start` ran, the state each hook
saw and whether `start` returned. The official release and the
compatible-mode build printed the same lines:

| Case | Official release | Fix mode |
|---|---|---|
| Killed in its body by another process, with a sequencer | no hook | `post_body`, then `post_start`, both in `UVM_STOPPED` |
| The same without a sequencer | no hook | the same |
| The same after `start` with `call_pre_post` 0 | no hook | `post_start` only |
| Killed while `post_body` waits 5 ns | `post_body` once | `post_body` once, then `post_start` |
| The body calls `kill` of its own sequence | no hook | `post_body`, then `post_start` |
| `stop_sequences` of the sequencer | no hook | `post_body`, then `post_start` |
| A parent killed while its child is in its body | no hook in either | both run their hooks |
| The same parent calls `kill` of its own sequence | no hook in either | the parent runs its hooks; the child does not |

In every case the state was `UVM_STOPPED` afterwards. `start` returned, except
for the children, whose `start` was called in the body of the killed parent.
The compatible-mode build serves as the reverted change. Four mutations of
the fix mode were caught: without the new process in `m_kill`, every case
killed by another process lost its hooks; without the call in `start`, the
sequence that killed itself lost them; without the state check of
`post_body`, the sequence killed in `post_body` ran it twice; and without
the check of `call_pre_post`, `post_body` ran after `call_pre_post` 0.
Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#full-suite).

## Limits

- `kill` drops the automatic phase objection as before, so it is dropped
  before the hooks run. A hook that waits can outlive the phase.
- When another process kills the sequence, `start` can return before the
  hooks finish, and a hook that waits runs on in the new process.
- A parent that kills itself also kills its children. Their hooks start in
  the process of the parent, which ends at once, so they do not run.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "r59$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-9]-*.patch
done
for lib in 2020.3.2 2020.3.2-r59compat 2020.3.2-r59fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=kill_post_hooks_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/kill_post_hooks_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#reproduction).
