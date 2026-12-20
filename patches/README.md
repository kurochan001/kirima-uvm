# Kirima UVM patches

[日本語](README.ja.md) · [Development plan](../docs/development-plan.md) · [Third-party notices](../THIRD_PARTY_NOTICES.md)

This directory holds patches for [Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm).
**There are no patches yet.** The first one arrives in [M1](../docs/development-plan.md#what-m1-should-show).

## License

| Lines | License |
|---|---|
| From the official release, including removed and context lines | `Apache-2.0`, without the LLVM exception |
| Added by Kirima UVM | The [project license](../LICENSE) (`Apache-2.0 WITH LLVM-exception`) |

Add unmodified copies of `LICENSE.txt` and `NOTICE.txt` from the official
archive to this directory together with the first patch.

## Writing a patch

- Use one file per change, numbered in the order of application, such as `0001-<summary>.patch`. Keep behavior corrections and optimizations separate.
- Before the diff, state the clause, test IDs, compatibility impact, related upstream report, conditions for removal and the licenses in the table above.
- Keep the copyright and license notices in each official file you change. Directly below them, add a comment stating that Kirima UVM changed the file, with the year and a summary.
