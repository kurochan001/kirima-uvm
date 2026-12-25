# M3 DPI GLOB-LITERAL — ordinary characters in patterns

[日本語](glob-literal.ja.md) · [Patch 0134](../patches/0134-glob-literal.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.3.3.1 gives the simplified notation of `uvm_is_match` three
special characters: `*`, `+` and `?`. Every other character stands for itself.
UVM 2020.3.2 treats a leading `^` as an anchor. With DPI it also treats a
trailing `$` as one and passes `^`, `$`, `|`, `{`, `}` and the backslash on to
the C library, where they keep their meaning in regular expressions.

In the fix mode, [0134](../patches/0134-glob-literal.patch) writes the
simplified notation as a regular expression that quotes these characters, before
it calls the C code, which is unchanged. Without DPI it keeps a leading `^` as a
character. Its macro is `KIRIMA_UVM_FIX_GLOB_LITERAL`. Regular expressions
between slashes work as before.

## Results on 25 December 2026

One test of the suite covers this. It needs DPI, so the ledger lists it for
Verilator only. With Verilator 5.054 on macOS arm64 with the seeds 1 and 73 it
fails with the official release and the compatible-mode build and passes with
the fix build.

[`glob_literal_controls.sv`](glob_literal_controls.sv) compares 23 patterns with
matching and other strings and reads settings whose scopes hold the characters.
Some of the lines, where 1 is a match:

| Pattern and string | Official release, with DPI | Official release, without DPI | Fix mode |
|---|---:|---:|---:|
| `^top` and `^top` | 0 | 0 | 1 |
| `^top` and `top` | 1 | 1 | 0 |
| `top$` and `top` | 1 | 0 | 0 |
| `a\|b` and `a` | 1 | 0 | 0 |
| `a{2}` and `aa` | 1 | 0 | 0 |
| `a\b` and `a\b` | 0 | 1 | 1 |

In the fix mode the build without DPI, on kirimasim 0.7.2, printed the same
lines as the build with DPI on Verilator. In the official release they differ.
The compatible-mode build printed the same lines as the official release in both
cases.

The compatible-mode build serves as the reverted change. We also broke the fix
in seven ways, such as leaving out one of the characters or the end of the
expression, and the output changed each time.

[The page of 0135](config-field.md#full-suite) has the full suite.

## Limits

- **A testbench that uses `^` or `$` as an anchor in the simplified notation,
  such as `^top.*`, matches nothing useful in the fix mode.** Leave the anchor
  out, because the notation always covers the whole string, or write a regular
  expression between slashes.
- The library keeps up to 4,096 converted patterns and then starts again.
