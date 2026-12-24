# M3 CORE CONFIG-OP — operations of the automatic configuration

[日本語](config-op.ja.md) · [Patch 0098](../patches/0098-config-op.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 13.1.5.1 says that `apply_config_settings` passes each matching
resource to `do_execute_op` as a `UVM_SET` operation, and then to `set_local` if
the user hook of the operation is still enabled. UVM 2020.3.2 calls only
`set_local`, whose default implementation calls `do_execute_op`. A component
that overrides `set_local` therefore gets no operation, and `disable_user_hook`
has no effect (group L039).

In the fix mode, [0098](../patches/0098-config-op.patch) follows both steps.
While `apply_config_settings` calls `set_local`, the default implementation does
not execute the operation again. A direct call of `set_local` still executes it.
Without the macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_CONFIG_OP`.

[`base_event_controls.sv`](base_event_controls.sv) applies the value 41 to a
field that holds 3. The official release and the compatible-mode build printed
the same lines:

| Component | Official release: operations, `set_local`, value | Fix mode: operations, `set_local`, value |
|---|---|---|
| Override that calls `super.set_local` | 1, 1, 41 | the same |
| Override that does not call it | 0, 1, 3 | 1, 1, 41 |
| Operation that disables the hook | 1, 1, 41 | 1, 0, 41 |
| Direct call of `set_local` | 1, 1, 41 | the same |

The compatible-mode build serves as the reverted change. In mutations of the
fix, executing the operation again in `set_local` changed three lines, and
ignoring the hook or not forgetting the applied resource one each. Verilator
5.054 printed the same 48 lines as kirimasim for the fix-mode build.

The full-suite results for 0001 to 0100 are in
[CORE-SERVICE-BASE](core-service-base.md#full-suite).

## Limits

- The two DEVIATION tests of L038 still fail. Their component has no field
  macros, and by default UVM 2020.3.2 looks up only the names of registered
  fields, a documented difference from the standard. With
  `+define+UVM_COMPONENT_CONFIG_MODE_DEFAULT=CONFIG_STRICT` and this fix, both
  match. The two L039 tests are built with that macro.
- A component that overrides `set_local` without calling `super` to keep its
  fields unchanged must now also handle the operation.

## Reproduction

Prepare the builds as in [CORE-SERVICE-BASE](core-service-base.md#reproduction).
The commands for `base_event_controls.sv` are there too.
