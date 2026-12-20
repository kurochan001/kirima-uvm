# Kirima UVM

[日本語](README.ja.md)

Kirima UVM aims to implement the Universal Verification Methodology (UVM)
in SystemVerilog for multiple simulators. The initial target is IEEE 1800.2-2020.

## Project status

This repository is in the planning stage. It has no library release yet.

## Verification approach

We plan to use the independent [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests)
suite to check behavior against expectations derived from the standard.
For each difference, we will record the relevant clause, the test case,
and the library and simulator versions needed to reproduce it.
