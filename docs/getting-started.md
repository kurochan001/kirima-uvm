# Getting started

[日本語](getting-started.ja.md) · [README](../README.md) · [What the fix mode changes](fix-mode-changes.md) · [Why it is faster](speedups.md) · [FAQ](faq.md)

This page leads from the download to a small test in both modes, and then to
your own testbench. We ran every command here on macOS arm64 with the published
archive, Verilator 5.054 and
[kirimasim](https://github.com/kurochan001/kirimasim) 0.7.2.

## 1. Choose a mode

![The official release and 135 patches give one source. Without a macro it is the compatible mode, with KIRIMA_UVM_FIX_ALL the fix mode.](diagrams/modes.svg)

| You want to | Mode | Define |
|---|---|---|
| Run a testbench faster with the same results | Compatible | Nothing |
| See how a testbench behaves with a library closer to the standard | Fix | `KIRIMA_UVM_FIX_ALL` |
| Get one correction and nothing else | Single fix | `KIRIMA_UVM_FIX_<task>`, from [the list of macros](fix-mode-changes.md#all-macros) |

Start with the compatible mode if you are unsure. How much time it saves
[depends on the testbench](speedups.md#will-it-help-my-testbench).

## 2. Get the library

One archive holds both modes. The third command compares its hash with the
published one and has to print `OK`. On Linux use `sha256sum` instead of
`shasum -a 256`.

```sh
curl -LO https://github.com/kurochan001/kirima-uvm/releases/download/v2020.3.2-1/kirima-uvm-2020.3.2-1.tar.gz
curl -LO https://github.com/kurochan001/kirima-uvm/releases/download/v2020.3.2-1/kirima-uvm-2020.3.2-1.tar.gz.sha256
shasum -a 256 -c kirima-uvm-2020.3.2-1.tar.gz.sha256
tar -xzf kirima-uvm-2020.3.2-1.tar.gz
export UVM_HOME="$PWD/kirima-uvm-2020.3.2-1"
```

All versions are on the
[release page](https://github.com/kurochan001/kirima-uvm/releases). You can also
[build the archive](../release/BUILD.md) from the official release and the
patches.

## 3. Run a small test

Save this as `hello.sv`. The test takes an element from an empty queue. Clauses
11.3.2.8 and 11.3.2.9 of the standard ask for a warning in this case, and the
official release gives none.

```systemverilog
module top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class hello extends uvm_test;
    `uvm_component_utils(hello)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
      uvm_queue #(int) q = new("q");
      phase.raise_objection(this);
      void'(q.pop_front());  // the queue is empty
      `uvm_info("HELLO", "the library runs", UVM_NONE)
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("hello");
endmodule
```

Verilator, compatible mode:

```sh
verilator --binary --timing --timescale 1ns/1ps -Wno-fatal --Mdir obj_compat \
  +incdir+$UVM_HOME/src +define+UVM_NO_DPI \
  $UVM_HOME/src/uvm_pkg.sv hello.sv --top-module top
./obj_compat/Vtop
```

kirimasim, compatible mode:

```sh
kirimasim --timescale=1ns/1ps +incdir+$UVM_HOME/src -DUVM_NO_DPI \
  $UVM_HOME/src/uvm_pkg.sv hello.sv
```

For the fix mode add `+define+KIRIMA_UVM_FIX_ALL` on Verilator, with another
directory such as `--Mdir obj_fix`, or `-DKIRIMA_UVM_FIX_ALL` on kirimasim. On
both simulators the runs differ in the same lines:

| Output | Compatible | Fix |
|---|---|---|
| `[HELLO] the library runs` | Yes | Yes |
| `[QUEUEPOP] pop_front: queue is empty. Returning the default value` | No | Yes |
| `UVM_WARNING :` in the summary | 2 | 3 |

The other two warnings, `NO_DPI_USED` and `NO_VISIT_CHECK`, come from the
official release because of `UVM_NO_DPI`. In the compatible mode kirimasim
prints a warning of its own about the empty queue. That one is not a UVM
message, so report catchers do not see it.
[The page of this fix](../checks/queue-empty.md) has the details.

## 4. Use it with your testbench

1. Run the testbench with the official release and keep the log.
2. Replace the path of the library by `UVM_HOME` and define nothing. Your own
   code stays as it is.
3. Run it with the same seed and compare the logs. The library reports its path
   in messages, so remove the paths first:

```sh
sed -E 's|[^ ]*/src/|src/|g' official.log > a.txt
sed -E 's|[^ ]*/src/|src/|g' kirima.log > b.txt
diff a.txt b.txt
```

Lines with the run time or the command line may differ. A warning that the
simulator itself prints can name another column of the same line. If a UVM
message, a random value or the order differs, please
[report it](../CONTRIBUTING.md): the compatible mode should not change them.

For the fix mode, define `KIRIMA_UVM_FIX_ALL` when you compile the library and
when you compile the testbench, because both include macros of the library.

## 5. If the fix mode shows a new error

The fix mode changes behavior on purpose, and a new message can point to a real
problem in the testbench.

1. Look up the id or the situation in
   [what the fix mode changes](fix-mode-changes.md).
2. Define only the macro of that fix to confirm the cause.
3. Correct the testbench, or leave the fix out.

`KIRIMA_UVM_FIX_ALL` has no exceptions. To leave one fix out, define all the
others. This example leaves out `QUEUE_EMPTY` and defines 124 macros:

```sh
grep -ho '^`define KIRIMA_UVM_FIX_[A-Z0-9_]*$' "$UVM_HOME"/src/kirima/fix_*.svh |
  awk '{print "-D" $2}' | grep -v -e '_SVH$' -e QUEUE_EMPTY > fixes.txt
kirimasim --timescale=1ns/1ps +incdir+$UVM_HOME/src -DUVM_NO_DPI $(cat fixes.txt) \
  $UVM_HOME/src/uvm_pkg.sv hello.sv
```

## If something goes wrong

| What you see | Cause | What to do |
|---|---|---|
| `malloc.h` not found while compiling the DPI code on macOS | The official C code includes a header that macOS lacks | Define `UVM_NO_DPI`, as in the examples |
| `NO_DPI_USED` or `NO_VISIT_CHECK` | Messages of the official release for `UVM_NO_DPI` | No action |
| The fix mode seems to have no effect | The macro reached only one of several compile steps | Pass it to every step that compiles `uvm_pkg.sv` or includes `uvm_macros.svh` |
| kirimasim rejects `uvm_sequence_library` | It does not support two constructs of the class | Use Verilator for these tests |
| `uvm_reg_mem_built_in_seq` cannot be constructed | The standard makes the class abstract, and so does [0005](../checks/virtual.md) | Derive a class from it |

## Next

- [Why the library is faster, and how to tell whether it helps you](speedups.md)
- [What the fix mode changes](fix-mode-changes.md)
- [The limits of our checks](compatible-build.md#what-we-did-not-check)
