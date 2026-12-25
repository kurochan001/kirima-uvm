# M3 CONFIG CONFIG-FIELD — expressions as field names

[日本語](config-field.ja.md) · [Patch 0135](../patches/0135-config-field-expression.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 C.4.2.2.1 lets both `inst_name` and `field_name` of
`uvm_config_db::set` be simplified notation or regular expressions. UVM 2020.3.2
supports this for `inst_name` only. It finds a setting by its exact field name,
so nothing ever reads a setting for `limit*`.

In the fix mode, [0135](../patches/0135-config-field-expression.patch) changes
three methods. `get` also looks at the settings whose field name is an
expression that matches, `exists` takes them into account, and such a setting
ends `wait_modified` for the matching fields. Among the settings that match, the
highest precedence wins and then the latest one, as C.4.2.2.1 describes. Its
macro is `KIRIMA_UVM_FIX_CONFIG_FIELD`. A `get` of a type without any expression
only tests whether there is one.

## Results on 25 December 2026

One test of the suite covers this with regular expressions, which need DPI, so
the ledger lists it for Verilator only. With Verilator 5.054 on macOS arm64 with
the seeds 1 and 73 it fails with the official release and the compatible-mode
build and passes with the fix build.

[`config_field_controls.sv`](config_field_controls.sv) sets fields with `*`,
`+`, `?` and, with DPI, regular expressions:

| Case | Official release | Fix mode |
|---|---|---|
| `limit*` read as `limit3`, `limit` and `limi` | none, none, none | found, found, none |
| Name set after an expression, and the reverse | the name both times | the later one |
| In `build_phase`, `a*` set by the test and `a1` by a lower component | the lower component | the test |
| `exists` for `limit3` | 0 | 1 |
| Processes waiting for `wait1` when `wait*` is set | not woken | woken in the scope of the setting only |
| Another type, another scope | none | none |

A resource with the exact name that was set through `uvm_resource_db` keeps its
place before an expression of the same precedence. Reading a field drew the same
random numbers from the process with and without a matching expression. The
compatible-mode build printed the same lines as the official release. kirimasim
0.7.2 and Verilator agreed.

The compatible-mode build serves as the reverted change. We also broke the fix
in 11 ways, such as ignoring the order or the precedence of settings, waking
other scopes or allocating an extra object, and the output changed each time.

### Full suite

We ran the whole suite with 0001 to 0135 on the local build of kirimasim 0.7.0
with the default seed, 1 and 73.

| Comparison | Result |
|---|---|
| Compatible-mode build and official release: 2,829 verdicts and reasons | the same |
| The same: whole output of 2,517 tests, three seeds | 0 differences |
| Fix mode with 0001 to 0135 and with 0001 to 0127: 2,829 verdicts and reasons | the same: 2,620 match, 61 fail, 148 unsupported |
| The same: whole output of 2,562 tests, three seeds | 1 line in 1 test |

The line is the message `NOMAXQUITOVR` in
`u06/test_report_server_nonoverridable_quit_limit`, which
[0133](setting-reports.md) turns into a warning. The verdicts do not change
because kirimasim cannot run the tests that these patches fix.

A fix patch must not change the compatible build.
[`compare_source.py`](../tools/compare_source.py) preprocesses two builds with
Verilator and compares them token by token. The compatible-mode build of 0001 to
0135 is the same as that of 0001 to 0127 with all five sets of DPI defines. The
runs above used a draft of 0130 with a constant `1 &&` in front of one
condition, which we removed afterwards.
[The evaluation of the compatible build](../docs/compatible-build.md) therefore
also holds for the final one.

In the fix mode a `get` takes 6 more instructions of the kirimasim VM than with
0001 to 0127, for example 673 instead of 667 with one setting. An item, a whole
environment and a `get` among 64 settings took the same time within the
variation of five runs on kirimasim 0.7.2.

## Limits

- Lookups through `uvm_resource_db` and `uvm_resource_pool` still compare names
  exactly.
- The automatic configuration of components does too: a setting for `auto*` does
  not change a field `auto1` that a field macro declares, although a `get` finds
  it. 5.3.12 takes the name of the property from the name of the resource and
  does not mention expressions, so we left this as it is.
- **A testbench that sets a field name with `*`, `+` or `?`, which had no effect
  before, can now read other values.**
- Every `get` of a type compares the field name with each expression that was
  set for this type.
