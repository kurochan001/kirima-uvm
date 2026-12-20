# Kirima UVM

[日本語](README.ja.md)

Kirima UVM is a SystemVerilog library project based on Accellera's official
Universal Verification Methodology (UVM) release. Our goal is to follow
IEEE 1800.2-2020 more closely.

## Why we started

Writing [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests)
clause by clause raised questions. Why do some pairs of operation flags
trigger an error while others pass silently? Does the packer's minimum
capacity include its internal bookkeeping?

We started Kirima UVM to explore these questions in working code. We'll run
the same tests against the official release and each small change that
brings behavior closer to a clear requirement. Where the standard admits
more than one reading, we'll document the case for each and its impact on users.

## Project status

We are planning the first changes against Accellera UVM 2020.3.2.
Kirima UVM has no implementation, release or conformance assessment yet.

- The [development plan](docs/development-plan.md) describes how to compare
  versions and when each milestone is complete.
- The [work list](TODO.md) gives priorities, the first change and its controls.
- The [failure analysis](docs/failures.md) and [381-case index](docs/failures.csv)
  connect each investigation to its evidence.

## Verification approach

We use an independent test suite with expectations derived from the standard
and plan to compare results across simulators. For each difference we record
the clause, test, library and simulator versions, and run settings, then check
the implementation, possible interpretations, the test and the environment.
