# M3 CORE COMPONENT-RENAME — a new name for a component

[日本語](component-rename.ja.md) · [Patch 0099](../patches/0099-component-rename.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 5.3.4.1 says that `set_name` replaces the name of an object,
and 13.1.3.2 forms the full name of a component from that name. Clause 13.1
makes no exception for components. UVM 2020.3.2 reports the error `INVSTNM` and
keeps the name (group L024).

In the fix mode, [0099](../patches/0099-component-rename.patch) renames the
component in its parent and updates the full names and the report handler names
of the component and of everything below it. An empty name, or the name of
another child of the same parent, still gives the official error. Without the
macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_COMPONENT_RENAME`.

[`base_event_controls.sv`](base_event_controls.sv) renames `child` in the tree
`parent.child.below`. The official release and the compatible-mode build printed
the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| Rename the child to `renamed` | error, `parent.child` | `parent.renamed` |
| Full name and report handler of the component below | `parent.child.below` | `parent.renamed.below` |
| Lookup by the old and by the new name | found, not found | not found, found |
| Rename to the name of a sibling, to an empty name | error | error |
| Rename to its own name | error | no error |
| Rename the parent to `moved` | error | `moved.renamed.below` |

The compatible-mode build serves as the reverted change. All four mutations of
the fix changed the output: one to five lines each. Verilator 5.054 printed the
same 48 lines as kirimasim for the fix-mode build.

The full-suite results for 0001 to 0100 are in
[CORE-SERVICE-BASE](core-service-base.md#full-suite).

## Limits

- Settings that were applied before the change stay, and later lookups use the
  new name. Resources with the old path as their scope no longer match.
- Do not rename a component while a loop over the children of its parent, such
  as a phase traversal, is running.

## Reproduction

Prepare the builds as in [CORE-SERVICE-BASE](core-service-base.md#reproduction).
The commands for `base_event_controls.sv` are there too.
