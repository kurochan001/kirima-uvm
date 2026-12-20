# Kirima UVM patches

[日本語](README.ja.md) · [Development plan](../docs/development-plan.md) · [Third-party notices](../THIRD_PARTY_NOTICES.md)

This directory holds patches for [Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm).
[0001](0001-field-op-flags.patch) makes `uvm_field_op::set` report multiple operations even when COPY is absent. [Checks and results](../checks/README.md)

Apply [0002](0002-field-write-mask.patch) after 0001 to correct the byte enables and data alignment for individual field writes. [Checks and results](../checks/mask.md)

## License

| Lines | License |
|---|---|
| From the official release, including removed and context lines | `Apache-2.0`, without the LLVM exception |
| Added by Kirima UVM | The [project license](../LICENSE) (`Apache-2.0 WITH LLVM-exception`) |

[LICENSE.txt](LICENSE.txt) and [NOTICE.txt](NOTICE.txt) are unmodified copies from the official archive.

## Writing a patch

- Use one file per change, numbered in the order of application, such as `0001-<summary>.patch`. Keep behavior corrections and optimizations separate.
- Before the diff, state the clause, test IDs, compatibility impact, related upstream report, conditions for removal and the licenses in the table above.
- Keep the copyright and license notices in each official file you change. Directly below them, add a comment stating that Kirima UVM changed the file, with the year and a summary.
