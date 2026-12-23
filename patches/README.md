# Kirima UVM patches

[日本語](README.ja.md) · [Development plan](../docs/development-plan.md) · [Third-party notices](../THIRD_PARTY_NOTICES.md)

This directory holds patches for [Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm).
[0001](0001-field-op-flags.patch) makes `uvm_field_op::set` report multiple operations even when COPY is absent. [Checks and results](../checks/README.md)

Apply [0002](0002-field-write-mask.patch) after 0001 to correct the byte enables and data alignment for individual field writes. [Checks and results](../checks/mask.md)

0001 and 0002 are fix-mode patches. For now they are always active, without a
macro. [Stage C0 of the plan](../docs/development-plan.md#compatible-mode-stages)
rewrites them with `` `ifdef `` blocks.

## License

| Lines | License |
|---|---|
| From the official release, including removed and context lines | `Apache-2.0`, without the LLVM exception |
| Added by Kirima UVM | The [project license](../LICENSE) (`Apache-2.0 WITH LLVM-exception`) |

[LICENSE.txt](LICENSE.txt) and [NOTICE.txt](NOTICE.txt) are unmodified copies from the official archive.

## Patch kinds

| Kind | Behavior | How it is written | Modes |
|---|---|---|---|
| Performance patch | Same as the official release, including output, random results and execution order | Replaces official code | Compatible and fix modes |
| Fix patch | Changed to follow the standard | Wraps the change in `` `ifdef KIRIMA_UVM_FIX_<task> `` and keeps the official code when the macro is undefined | Fix mode only |

The [development plan](../docs/development-plan.md#patch-kinds-and-mode-selection) gives the acceptance criteria. The macro names will be settled in C0.

## Writing a patch

- Use one file per change, numbered in the order of application, such as `0001-<summary>.patch`. Both kinds share one sequence. Never mix a behavior correction and an optimization in one patch.
- Before the diff, state the kind, the macro name for a fix patch, the clause or the operation sped up, test IDs, compatibility impact, related upstream report, conditions for removal and the licenses in the table above.
- For a performance patch, state how it was shown to match the official release, such as equivalence checks, whole-output comparison and seeds.
- Keep the copyright and license notices in each official file you change. Replace a blank or comment-only line directly below them with a comment stating that Kirima UVM changed the file, with the year and a summary. Adding a line would shift the line numbers of later messages. 0001 and 0002 add one line each and are rewritten in C0.
