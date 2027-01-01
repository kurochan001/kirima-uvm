# Kirima UVM 2020.3.2-2

[日本語](README.ja.md)

This is a modified version of
[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm), a
library for IEEE 1800.2-2020. It holds the patches 0001 to 0135 of
[Kirima UVM](https://github.com/kurochan001/kirima-uvm). Accellera and IEEE
have neither made nor endorsed it. It is a development version.

One source tree has two modes:

| Mode | How to select it | Behavior |
|---|---|---|
| Compatible | Define nothing | As the official release, with faster code |
| Fix | Define `KIRIMA_UVM_FIX_ALL` | Adds 125 corrections toward the standard |

You can also enable single corrections. Each file `src/kirima/fix_<task>.svh`
describes one and names its macro, such as `KIRIMA_UVM_FIX_QUEUE_EMPTY`.

## Use it

Set `UVM_HOME` to this directory and compile `src/uvm_pkg.sv` before your
testbench:

```sh
verilator --binary --timing --timescale 1ns/1ps -Wno-fatal +incdir+$UVM_HOME/src \
  +define+UVM_NO_DPI $UVM_HOME/src/uvm_pkg.sv top.sv --top-module top
kirimasim --timescale=1ns/1ps +incdir+$UVM_HOME/src -DUVM_NO_DPI \
  $UVM_HOME/src/uvm_pkg.sv top.sv
```

For the fix mode, add `+define+KIRIMA_UVM_FIX_ALL` (Verilator) or
`-DKIRIMA_UVM_FIX_ALL` (kirimasim). The define must reach the compilation of
`uvm_pkg.sv` and of your testbench.

The examples leave out the DPI code. To use it, compile
`src/dpi/uvm_dpi.cc` as with the official release and drop `UVM_NO_DPI`. On
macOS the official C code does not compile as it is, because it includes
`malloc.h`.

## What we checked

- **Compatible mode:** the same output as the official release in every
  comparison on kirimasim 0.7.0 and 0.7.2 and on Verilator 5.054.
  [Evaluation](https://github.com/kurochan001/kirima-uvm/blob/v2020.3.2-2/docs/compatible-build.md)
- **Fix mode:** 2,620 of the 2,829 tests of
  [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests)
  match on kirimasim, 306 more than with the official release. No test that
  matched before fails.
  [Evaluation](https://github.com/kurochan001/kirima-uvm/blob/v2020.3.2-2/docs/fix-build.md)
- **iverilog-uvm and Xezim:** a small test runs in both modes. In the fix mode
  2,576 of the 2,829 tests match on iverilog-uvm. On Xezim we ran only 194
  related tests, of which 178 match. A full comparison with the official release
  is still open.
  [Record](https://github.com/kurochan001/kirima-uvm/blob/v2020.3.2-2/checks/n5.md)

## Changes since 2020.3.2-1

- The fix mode now loads on iverilog-uvm (0075 and 0077). 2020.3.2-1 stops there
  with a syntax error.
- The TLM register adapter and the cyclic selection of the sequence library,
  which failed in the fix mode on Xezim, now work (0075 and 0129).
- After preprocessing, the code of the compatible mode is the same as in
  2020.3.2-1.

## Before you use it

- We have not run it on simulators other than those above. Commercial simulators
  are out of scope, so whether it works on them is not known.
- Equal output in our tests does not show that every testbench behaves the same.
- The fix mode changes behavior on purpose. A testbench that relies on the
  official behavior can report new errors or run in another order.
- This is no claim of conformance to the standard. AI derived and reviewed the
  expectations of the tests, and no person has approved them against the
  standard.

## Files and licenses

- `src/` and `compat/` come from the official release. Each file that we changed
  says so near its top. Our own files are in `src/kirima/`.
- `LICENSE.txt` (Apache-2.0) and `NOTICE.txt` are those of the official release
  and cover its files, including the ones that we changed.
- `LICENSE-KIRIMA.txt` (Apache-2.0 WITH LLVM-exception) covers our own files.
- `DEVIATIONS.md` and `README.accellera.md` describe the official release. The
  HTML pages of the official release are not included.
- `KIRIMA.json` names the official archive, every patch and their hashes. The
  [build steps](https://github.com/kurochan001/kirima-uvm/blob/v2020.3.2-2/release/BUILD.md)
  create this archive from them.

Please report problems in the
[issues of Kirima UVM](https://github.com/kurochan001/kirima-uvm/issues), not to
Accellera.
