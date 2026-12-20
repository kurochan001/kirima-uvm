# Kirima UVM

[日本語](README.ja.md)

[![License: Apache-2.0 WITH LLVM-exception](https://img.shields.io/badge/license-Apache--2.0%20WITH%20LLVM--exception-blue)](LICENSE)

Kirima UVM is an independent project to improve both IEEE 1800.2-2020
conformance and simulation speed for SystemVerilog testbenches that use
the Universal Verification Methodology (UVM).
Our starting point is [Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm).

**Planning stage.** This repository contains a development plan, an analysis
of the official release, a preliminary performance study and a Python tool for
indexing results. Kirima UVM has no implementation, release or conformance
assessment yet.

## Why we started

Writing [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests)
clause by clause raised questions. Why do some pairs of operation flags
trigger an error while others pass silently? Does the packer's minimum
capacity include its internal bookkeeping?

We started Kirima UVM to explore these questions in working code. We'll run
the same tests against the official release and each small change that
brings behavior closer to a clear requirement. Where the standard admits
more than one reading, we'll document the case for each and its impact on users.

## Compatibility and performance

We aim to keep existing testbenches working. When a correction changes
observable behavior, we'll document the clause and the impact on users.
We'll profile representative workloads and replace costly operations one
at a time, keeping the public API and checking that results stay the same.

We'll first test portable SystemVerilog changes on multiple simulators.
Then we'll measure what [kirimasim](https://github.com/kurochan001/kirimasim)
can accelerate further. Our [32-bit packer experiment](docs/performance.md)
shows why we measure both short tests and sustained workloads.

## Explore the results

- The [development plan](docs/development-plan.md) describes how to compare
  versions and when each milestone is complete.
- The [work list](TODO.md) gives priorities, the first change and its controls.
- The [failure analysis](docs/failures.md) and [381-case index](docs/failures.csv)
  connect each investigation to its evidence.

Start with `FLAGS` in the index. Under clause 5.7.2.2, PACK + UNPACK did
not trigger the expected error, while COPY + COMPARE did. The 381 entries
record differences from test expectations. Their causes still need review.

From the repository root, check the index and its generator with Python 3.10+
and the standard library. These checks run offline without a simulator.

```sh
python3 -m unittest discover -s tests
python3 tools/failure_index.py --help
```

To repeat the simulation and rebuild the CSV, follow the
[reproduction instructions](docs/failures.md#reproduction).

## Verification approach

We use an independent test suite with expectations derived from the standard
and plan to compare results across simulators. For each difference we record
the clause, test, library and simulator versions, and run settings, then check
the implementation, possible interpretations, the test and the environment.

## Contributing

See [how to contribute](CONTRIBUTING.md) for reporting a difference or
proposing a change. Report [security issues](SECURITY.md) privately.

## License

Kirima UVM uses the Apache License 2.0 with LLVM Exceptions
(`Apache-2.0 WITH LLVM-exception`). See [LICENSE](LICENSE) and the
[reading copies](LICENSE.md). “The kirima-uvm Authors” refers to the
contributors in the Git history.

The Accellera library is obtained separately under its own license.
See [third-party notices](THIRD_PARTY_NOTICES.md) for the sources of the
index and the materials used for verification.
