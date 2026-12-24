# M3 READ MEM-MAP-ACCESS — the access of a memory in one address map

[日本語](mem-map-access.ja.md) · [Patch 0104](../patches/0104-mem-map-access.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.6.4.6 says that `get_access` of a memory takes the
restrictions of the address map into account. UVM 2020.3.2 does this only if the
memory is in more than one map. A read-write memory that is only in a read-only
map is reported as `"RW"` (groups I008 and I029).

In the fix mode, [0104](../patches/0104-mem-map-access.patch) always applies the
rights given to `add_mem`. `get_rights` still returns `"RW"` for a memory in one
map, as 18.6.4.5 says. Without the macro the official code is compiled and each
line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_MEM_MAP_ACCESS`.

[`read_reg_controls.sv`](read_reg_controls.sv) puts one memory into a single map
with each of the three rights and accesses it through the backdoor. The official
release and the compatible-mode build printed the same lines:

| Memory, rights in the map | Official release: `get_access`, backdoor `write`, `read` | Fix mode |
|---|---|---|
| RW, RW | RW, `UVM_IS_OK`, `UVM_IS_OK` | the same |
| RW, RO | RW, `UVM_IS_OK`, `UVM_IS_OK` | RO, `UVM_NOT_OK`, `UVM_IS_OK` |
| RW, WO | RW, `UVM_IS_OK`, `UVM_IS_OK` | WO, `UVM_IS_OK`, `UVM_NOT_OK` |
| RO, RW or RO | RO, `UVM_NOT_OK`, `UVM_IS_OK` | the same |

`poke` and `peek` succeeded in all cases and in all builds. `get_access` of a
memory in two maps returned the same in all builds. The compatible-mode build
serves as the reverted change. Ignoring the rights changed six lines, and
applying them only with an explicit map changed three. Verilator 5.054 printed
the same lines as kirimasim for the official release and for the fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Limits

- A model that gives a memory a read-only map and writes it through the backdoor
  now gets `UVM_NOT_OK`. `poke` still writes it.
- A read-only memory in a write-only map has no valid access. The official error
  for this pair, which a memory in two maps already gave, now also appears for a
  memory in one map.

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `read_reg_controls.sv` are there too.
