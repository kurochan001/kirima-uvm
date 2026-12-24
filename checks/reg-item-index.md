# M3 RAL REG-ITEM-INDEX — value indices outside the values of a register item

[日本語](reg-item-index.ja.md) · [Patch 0074](../patches/0074-register-item-index.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 19.1.1.2.4 says that `uvm_reg_item::set_value` with an index
equal to or greater than `get_value_size` issues a warning and ignores the
request, and that `get_value` with such an index issues a warning and returns 0.
UVM 2020.3.2 grows the value array to hold the index, and returns 0 from
`get_value` without a warning (group L136).

In the fix mode, [0074](../patches/0074-register-item-index.patch) makes both
methods report the warning `RegModel/INDEX` with the index and the number of
values; `set_value` then returns without a change, and `get_value` returns 0.
The library sets and reads only indices inside the values. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_REG_ITEM_INDEX`.

In [`ral_item_controls.sv`](ral_item_controls.sv) a report catcher counts the
warnings and errors of each case. Each row writes a value at an index and reads
it back. The official release and the compatible-mode build printed the same
lines:

| Item | Official release | Fix mode |
|---|---|---|
| One value: write and read index 1 | read `22`, 2 values | read 0, 1 value, 2 warnings |
| Three values: write and read index 2 | read `33` | read `33` |
| After an array of two: write and read index 5 | read `66`, 6 values | read 0, 2 values, 2 warnings |
| No values: write and read index 0 | read `77`, 1 value | read 0, no value, 2 warnings |

The compatible-mode build serves as the reverted change. A mutation that warned
but went on to grow the array was caught in the first and third rows. Verilator
5.054 printed the same lines as kirimasim for the official release and the
fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- A user frontdoor or backdoor that relied on `set_value` growing the array must
  call `set_value_size` first.
- The warning has no file and line, since a new message macro would move the
  line numbers of the library.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_item_controls.sv` are there too.
