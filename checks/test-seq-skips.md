# M3 READ TEST-SEQ-SKIPS — what the register sequences skip

[日本語](test-seq-skips.ja.md) · [Patch 0108](../patches/0108-test-seq-skips.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

The predefined sequences of UVM 2020.3.2 leave out other registers and memories
than IEEE 1800.2-2020 says:

- E.1 says that `uvm_reg_hw_reset_seq` reads all registers of the block. The
  official sequence does not read a register if none of its fields is compared
  (group I043).
- E.2.1 says that registers with unknown access policies cannot be tested by the
  bit-bash sequence. The official sequence writes the bits of fields with
  user-defined policies (group I044).
- E.5.1 says that a resource named `NO_MEM_SHARED_ACCESS_TEST` excludes a memory
  from `uvm_mem_single_access_seq`. The official sequence looks only for
  `NO_MEM_ACCESS_TEST`, `NO_MEM_TESTS` and `NO_REG_TESTS` (group I045).

In the fix mode, [0108](../patches/0108-test-seq-skips.patch) follows these
clauses. The reset sequence reads a register without compared fields but does
not check the value, unless `NO_REG_HW_RESET_TEST` resources exclude all its
fields. The bit-bash sequence skips the whole register if a field has an unknown
policy in one of its maps, and reports this. Without the macro the official code
is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_TEST_SEQ_SKIPS`.

[`read_reg_controls.sv`](read_reg_controls.sv) counts the accesses in
frontdoors. The official release and the compatible-mode build printed the same
lines:

| Case | Official release | Fix mode |
|---|---|---|
| Reset sequence, field without comparison | not read | read once, no error |
| Reset sequence, field without reset value | not read | the same |
| Reset sequence, register or its only field excluded by a resource | not read | the same |
| Bit bash, 16 bits with a user-defined policy | 32 writes | no writes |
| Bit bash, 8 of 16 bits with a user-defined policy | 16 writes | no writes |
| Memory sequence with `NO_MEM_SHARED_ACCESS_TEST` | 2 writes, 2 reads | no accesses |

The compatible-mode build serves as the reverted change. Reading registers with
excluded fields too changed one line, bashing unknown policies two, and looking
for another resource name two. Verilator 5.054 printed the same lines as
kirimasim for the official release and for the fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Limits

- Reading a register can change it. Use `NO_REG_HW_RESET_TEST` for registers
  that the reset sequence must not read.

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `read_reg_controls.sv` are there too.
