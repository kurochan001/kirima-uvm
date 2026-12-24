# M3 PACK PACKER-CAPACITY — the number of bits in a packer

[日本語](packer-capacity.ja.md) · [Patch 0113](../patches/0113-packer-capacity.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 B.6.3 says that the default packer can store at least
`` `UVM_PACKER_MIN_BITS `` bits, 32768 by default. The packer of UVM 2020.3.2
has 32768 bits, but keeps its two positions in 64 of them. The last 64 bits of a
full packer are lost without a message (groups I036, I038 and I039).

In the fix mode, [0113](../patches/0113-packer-capacity.patch) gives the packer
64 bits more than the larger of `` `UVM_PACKER_MIN_BITS `` and 8 times
`` `UVM_PACKER_MAX_BYTES ``. The layout of the packed data does not change.
Without the macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PACKER_CAPACITY`.

[`base_limit_controls.sv`](base_limit_controls.sv) packs bytes, unpacks them,
and also sends them to other packers through `get_packed_bytes` and
`get_packed_ints`. The official release and the compatible-mode build printed
the same lines:

| Packed bits | Official release: wrong bytes | Fix mode |
|---|---|---|
| 8, 32696 and 32704 | 0 | 0 |
| 32712 | 1 | 0 |
| 32760 | 7 | 0 |
| 32768 | 8 | 0 |

`get_packed_size` returned the full size in all builds. A separate run packed
and unpacked 65536 bits. With `` `UVM_PACKER_MIN_BITS `` set to 65536, 4088 of
the 8192 bytes were wrong with the official release, which ignores this macro,
and none in the fix mode. With `` `UVM_PACKER_MAX_BYTES `` set to 8192, 8 bytes
were wrong with the official release and none in the fix mode. The
compatible-mode build serves as the reverted change. With 32 more bits instead
of 64, three and four bytes were wrong at the last two sizes, and with 63 more
bits one byte at the last. Verilator 5.054 printed the same 34 lines as
kirimasim for the fix-mode build. For the official release it differed in the
line for 32712 bits, where more bytes were wrong after the transfer through
`get_packed_ints`.

The full-suite results for 0001 to 0117 are in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#full-suite).

## Limits

- The packer still drops bits beyond its capacity without a message.

## Reproduction

Prepare the builds as in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#reproduction). The commands for
`base_limit_controls.sv` are there too.
