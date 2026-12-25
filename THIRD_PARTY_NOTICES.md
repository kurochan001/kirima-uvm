# Third-party notices and sources

[日本語](THIRD_PARTY_NOTICES.ja.md) · [README](README.md) · [Project license](LICENSE)

## Materials in this repository

- [`docs/failures.csv`](docs/failures.csv) combines observations from a local
  kirimasim run with test IDs, input fingerprints, classifications and
  references from the [kirimasim-uvm-tests ledger](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/coverage/known_causes.json)
  ([Apache-2.0 WITH LLVM-exception](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/LICENSE)).
  [`failure_index.py`](tools/failure_index.py) selects failures, groups them
  by category and notes, and assigns each to an investigation.
  The [measurement record](docs/failures.md#measurement-fingerprints) identifies the inputs.
- [LICENSE](LICENSE), the [reading copy](LICENSE.md) and the
  [Japanese reference translation](LICENSE.ja.md) come unchanged from
  [kirimasim](https://github.com/kurochan001/kirimasim/tree/1e4bf8f73a0c08eca301e146588d5ddc4b082501).

Lines from the official release in [patches](patches/README.md) and in the
[control patches](checks/controls) remain under `Apache-2.0` without the LLVM
exception. See the original [LICENSE.txt](patches/LICENSE.txt)
and [NOTICE.txt](patches/NOTICE.txt).

## Materials in the releases

The [archive of the modified library](release/README.md) contains `src/`,
`compat/`, `LICENSE.txt`, `NOTICE.txt`, `DEVIATIONS.md` and the README of
Accellera UVM 2020.3.2. These files stay under `Apache-2.0` without the LLVM
exception, including the ones that we changed; each of those carries a notice.
The files in `src/kirima/` are ours, under the [project license](LICENSE).

## External materials

The [test suite](https://github.com/kurochan001/kirimasim-uvm-tests/tree/c033dfd97fdb4ce859d51c1c594e62e55d55aff4)
fetches [Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm)
using its [version and hash lock](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/third_party/uvm.lock).
The upstream archive carries Apache-2.0 (`LICENSE.txt`) and its own
`NOTICE.txt`. The LLVM exception here does not apply to that archive.

The official archive, simulator, test suite, IEEE 1800.2-2020 text and raw logs
are outside this repository. Clause numbers refer to that edition of the
standard.
