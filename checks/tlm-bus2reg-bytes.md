# M3 RAL TLM-BUS2REG-BYTES — the bytes that bus2reg of the TLM adapter converts

[日本語](tlm-bus2reg-bytes.ja.md) · [Patch 0075](../patches/0075-tlm-bus2reg-bytes.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages) · [N5 checks](n5.md)

## What changed

IEEE 1800.2-2020 19.2.2.2.2 says that `uvm_reg_tlm_adapter::bus2reg` converts a
generic payload into a register operation. 12.3.4.2.10 says that the data length
is the number of bytes copied from the data array, and 12.3.4.2.12 says that an
empty byte enable array means that byte enables are not used, and that a short
array is a pattern applied repeatedly. UVM 2020.3.2 copies the whole data array,
and copies the byte enable array once, so an empty array disables every byte and
a short one disables the bytes after it (groups L139, L140 and L141).

In the fix mode, [0075](../patches/0075-tlm-bus2reg-bytes.patch) makes `bus2reg`
copy the data and the byte enables of the first data-length bytes only. Without
byte enables every one of those bytes is enabled; otherwise byte i takes entry i
modulo the byte enable length. As before, the low bit of an entry enables the
byte. `reg2bus` is unchanged. Without the macro the official code is compiled
and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the three groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_TLM_BUS2REG_BYTES`.

In [`ral_item_controls.sv`](ral_item_controls.sv), described in
[REG-ITEM-INDEX](reg-item-index.md), a payload with the six data bytes `11` to
`66` is converted with several data lengths and byte enable arrays. The lanes
are printed from byte 7 down to byte 0. The official release and the
compatible-mode build printed the same lines:

| Data length and byte enables | Official release | Fix mode |
|---|---|---|
| 4, none | `00000000`, data `665544332211` | `00001111`, data `44332211` |
| 4, four enabled | `00001111`, data `665544332211` | `00001111`, data `44332211` |
| 3, four enabled | `00001111`, data `665544332211` | `00000111`, data `332211` |
| 6, the pattern 0 1 | `00000010` | `00101010` |
| 6, the pattern 1 0 0 | `00000001` | `00001001` |
| 4, two of four zeros | `00000000` | `00000000`, data `44332211` |
| 4, a length of 6 for four entries | `00001111` | `00001111`, data `44332211` |
| `reg2bus` then `bus2reg`, 24 bits, enables 101 | `00000101`, data `a0b0c` | the same |

No case reported a message. The compatible-mode build serves as the reverted
change. A mutation that used the byte enables once, without repeating them, was
caught in the two pattern rows. Verilator 5.054 printed the same lines as
kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- Bytes beyond the width of `uvm_reg_byte_en_t` and data beyond
  `UVM_REG_DATA_WIDTH` are dropped, as before.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_item_controls.sv` are there too.
