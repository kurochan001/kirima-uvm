# C2 — Hash, matching and packing without changed results

[日本語](fast-functions.ja.md) · [C0 checks](compat.md) · [Loads](../docs/load.md) · [Plan](../docs/development-plan.md#compatible-mode-stages)

Patches 0118 to 0120 are the first performance patches, and 0127 extends the
last of them. They replace official code in both modes, and nothing that a
testbench can observe changes. All four speed up functions whose result depends
only on their arguments and the stored bits.

| Patch | Function | What it does now |
|---|---|---|
| [0118](../patches/0118-oneway-hash.patch) | `uvm_oneway_hash`, which makes the random seeds of components and sequences | Takes a byte at a time from a table of 256 entries instead of looping over the bits |
| [0119](../patches/0119-glob-match.patch) | `uvm_re_match` without DPI, which matches scopes of the config database, names and instance paths | Compares the characters before the first `*` or `?` at once and leaves the rest to the official loops |
| [0120](../patches/0120-packer-words.patch) | `pack_field_int` and `unpack_field_int` of `uvm_packer` | Copies up to 64 bits at once instead of bit by bit |
| [0127](../patches/0127-packer-arrays.patch) | The functions of `uvm_packer` for arrays, `pack_field`, `unpack_field`, `pack_string` and whole streams | Copies them in words of 64 bits |

0119 also keeps the prepared form of up to 4,096 expressions. In the fix mode
this saves the replacement of `+` by [GLOB-PLUS](glob-plus.md) on every call.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`. The [loads](../docs/load.md)
give the instructions of the kirimasim VM for one operation:

| Load | Entries | Official release | Compatible mode | Fix mode before | Fix mode after |
|---|---:|---:|---:|---:|---:|
| Create a component and run its phases | 100 | 39,384 | 23,663 | 39,452 | 23,731 |
| Config database get | 1 | 1,271 | 662 | 1,710 | 669 |
| | 64 | 41,637 | 7,403 | 70,642 | 7,410 |
| Config database get, settings ending in `*` | 64 | 41,653 | 8,355 | 72,258 | 8,362 |
| Pack and unpack a 32-bit value | 64 | 1,493 | 159 | 1,497 | 163 |

The other loads in [the table of C1](../docs/load.md#cost-of-one-operation) kept
their counts, with two exceptions. A config database set takes 0.4 percent fewer
instructions. A factory create with 64 overrides takes 10,592 instead of 10,340
in the compatible mode. This load never calls the changed functions for an
override: we counted no call of `uvm_re_match`. A library that only gained one
small helper function with a static table showed the same increase, so it comes
from the code that kirimasim generates. The median time in five runs was 930 µs
before and 925 µs after. In the fix mode the count was 10,592 already. In each
mode every load printed the same output before and after the patches.

We also measured the processor time of one operation with `--clock cpu_seconds`
in five runs that alternate between the libraries. Other programs were running
on the machine, so small differences do not show. The brackets give the widest
range that the samples allow.

| Load | Entries | Official release (µs) | Compatible mode (µs) |
|---|---:|---:|---:|
| Create a component and run its phases | 100 | 2,545 (2,439–2,587) | 2,414 (2,282–2,498) |
| Config database get | 1 | 70 (58–85) | 72 (47–95) |
| | 64 | 878 (854–892) | 517 (499–564) |
| Config database get, settings ending in `*` | 64 | 888 (863–903) | 571 (565–584) |
| Pack and unpack a 32-bit value | 64 | 304 (300–308) | 20 (17–27) |

For a get with a single setting there is no measurable gain, and for the
component the ranges overlap. We therefore timed the hash function alone, with
20,000 calls on a string of 46 characters in seven alternating runs. One call
took 98.5 µs (96.4–101.2) before 0118 and 13.5 µs (10.6–17.0) after it. A
component needs two calls, so about 170 µs of its 2,545 µs can go.

### Arrays, wide fields and strings

0127 followed later. Five more [loads](../docs/load.md) pack an array, a field
or a string, copy the stream to another packer and unpack it there. The table
gives the cost of one such round trip with the official release and with 0001 to
0127. The times come from five alternating runs with `--clock cpu_seconds`. For
8 bytes they were too short to measure.

| Functions | Bytes | Instructions, official | Instructions, compatible | Time, official (µs) | Time, compatible (µs) |
|---|---:|---:|---:|---:|---:|
| `pack_bits`, `get_packed_bits`, `set_packed_bits`, `unpack_bits` | 8 | 7,554 | 9,099 | – | – |
| | 256 | 164,290 | 192,898 | 21,617 (19,640–36,261) | 2,453 (924–5,011) |
| `pack_bytes`, `get_packed_bytes`, `set_packed_bytes`, `unpack_bytes` | 8 | 4,951 | 1,557 | – | – |
| | 256 | 135,895 | 30,759 | 12,941 (12,121–18,742) | 848 (315–1,510) |
| `pack_ints`, `get_packed_ints`, `set_packed_ints`, `unpack_ints` | 8 | 4,183 | 741 | – | – |
| | 256 | 123,223 | 12,459 | 12,712 (11,331–16,144) | 505 (199–1,104) |
| `pack_field`, `get_packed_longints`, `set_packed_longints`, `unpack_field` | 8 | 3,129 | 424 | – | – |
| | 256 | 92,409 | 5,818 | 11,024 (10,339–13,249) | 455 (-6–628) |
| `pack_string`, `get_packed_bytes`, `set_packed_bytes`, `unpack_string` | 8 | 1,972 | 1,743 | – | – |
| | 256 | 38,180 | 34,913 | 3,586 (3,446–3,844) | 1,853 (1,557–2,000) |

For single bits the instructions increase, but the time falls to about a ninth.
Writing one bit of the stream took much longer than one instruction usually
does, and 0127 writes 64 of them at once. `unpack_string` and
`set_packed_longints` are practically unchanged. The time on Verilator is
[in the table of all loads](../docs/load.md#results-of-the-patches).

### Full suite

We ran the full suite with six workers for each build, the default seed,
`UVM_NO_DPI` and 900 seconds per test. The compatible-mode build of 0001 to 0120
gave the same verdicts and reasons as the official release on all 2,829 tests,
and the same whole output on all 2,517 tests that print output. The fix-mode
build of 0001 to 0120 gave the same verdicts and reasons as the fix-mode build
of 0001 to 0117 on all 2,829 tests, and the same whole output on all 2,562 tests
that print output. It still has 2,620 matches, 61 failures and 148 unsupported.

The builds of 0001 to 0127 gave the same results. Their whole output was also
the same with the seeds 1 and 73.

## How we know that the results are the same

**The hash.** [`oneway_hash.py`](oneway_hash.py) cuts three parts out of the
function in both libraries: the start value of the CRC, the step for one byte
and the result. The text around them, which reads the string and handles the
seed, has to be identical, or the script stops. The table holds the CRC with its
bits in reverse order. The model states for every CRC, byte and seed that the
parts agree up to this order. By induction over the bytes the functions agree
for strings of every length, so no limit on the length is needed. The three
assertions held in kirimasim-formal and kirimasim-formal-native. Flipping one
bit in each of the 256 table entries and eight changes to the code were all
found by both tools. The parts, put together again, gave the same values as the
function in the library for 3,255 strings on kirimasim and Verilator 5.054.

**The matching.** Strings are outside the scope of the formal tools.
[`glob_match.py`](glob_match.py) cuts `uvm_re_match` out of both libraries and
compares the results:

- for every expression of up to five characters of `a`, `b`, `*`, `?`, `^`, `+`
  and `/` with every string of up to five characters of `a`, `b`, `*` and `^`,
  which is 26,764,920 pairs
- for 8,000,000 pairs with random expressions of up to 60 parts

There was no difference, with and without the GLOB-PLUS fix. For longer inputs
the argument is short: before the first `*` or `?` the official loop accepts
equal characters only, and the later code is unchanged. Nine of eleven changes
to the code gave different results. The other two cannot: one only stops
emptying one of the two tables, and the other drops a check of the length that
`substr` makes unnecessary.

**The packer.** [`packer_words.py`](packer_words.py) cuts both functions out of
both libraries and writes one model for each size from 0 to 64. For all 73
positions in a stream of 136 bits, every stream and every value, both versions
leave the same stream and position and return the same value. A further model
shows that a word is copied only if the size is 0 to 64 and 64 bits exist from
the position on. In all other cases the official loop still runs, and the script
checks that its text is the same. All 66 models held in both formal tools, and
ten changes to the code were all found.
[`packer_words_controls.sv`](packer_words_controls.sv) compares the real packers
of the libraries, also with X and Z in the values, negative sizes and positions
at the end of the stream. kirimasim printed the same lines before and after the
patch in each mode, and Verilator did so for the official release and the
compatible mode.

**Arrays, fields, strings and streams.** [`packer_arrays.py`](packer_arrays.py)
cuts the changed loops out of both libraries and stops if the text around them
differs. It writes two kinds of models:

- for the two functions that move one word, one model for each size from 0 to
  64, with all 73 positions in a stream of 136 bits
- for the 17 functions with the loops, two models for each size from 0 to 136
  bits in a stream of 256 bits

For every stream, array and value both versions leave the same stream and the
same array. kirimasim-formal showed this for all 339 models and
kirimasim-formal-native for 202. The other 137, for `set_packed_*`, contain
loops that the second tool does not take. We also made 15 wrong or changed
versions, and the models found 14. The other one drops the condition for the end
of the stream. The language already ignores bits outside the stream, so that
condition is only a precaution.

[`packer_arrays_controls.sv`](packer_arrays_controls.sv) compares the real
packers at every alignment, with sizes that end inside an element, negative or
too large sizes and X and Z in the fields, around the end of the stream and at
negative positions. kirimasim printed the same lines before and after the patch
in each mode, also with three other values of `UVM_PACKER_MAX_BYTES` and
`UVM_MAX_STREAMBITS`. The control found the same 14 versions. Verilator printed
the same lines for the official release and the compatible mode with three
seeds.

**The library as a whole.** The [compatibility probe](compat.md) records the
random state, the number of objects and the order in which processes wake up.
Its output was identical before and after the patches in both modes with the
default seed, 1 and 73.

## Limits

- The gain depends on the load. A testbench that creates few components, looks
  up few settings and packs nothing does not get faster.
- With DPI, `uvm_re_match` calls the regular expressions of C. That code is
  unchanged.
- `unpack_string` still copies one character at a time.
- The streams of the packer models have 136 or 256 bits. The controls cover the
  real width.
- Instructions describe only the kirimasim VM. On Verilator
  [the gains differ](../docs/load.md#results-of-the-patches).
- The times come from a machine that was busy with other work.
- The kirimasim build of these times contains assertions. In three loads it took
  1.5 to 2 times as long as the public releases 0.7.0 and 0.7.2, with almost the
  same number of instructions.
  [The evaluation](../docs/compatible-build.md#time-and-memory) gives times on a
  public release.

## Reproduction

Follow the [setup](../docs/failures.md#reproduction) for `KIRIMA_UVM`, `SUITE`
and `KIRIMASIM` and start in the repository root. Put the two formal tools on
PATH and use new output paths when repeating the runs. The exhaustive comparison
uses Verilator because it is faster. The models of each of the two packer
scripts leave about 5 GB of output from kirimasim-formal.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n117$mode" patches/00*.patch patches/010*.patch patches/011[0-7]*.patch
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p120$mode" patches/00*.patch patches/010*.patch patches/011*.patch patches/0120*.patch
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p127$mode" patches/00*.patch patches/010*.patch patches/011*.patch patches/012[0-7]*.patch
done
uvm="$SUITE/third_party/uvm"
old="$uvm/2020.3.2/src"
new="$uvm/2020.3.2-p120compat/src"

python3 checks/oneway_hash.py "$old" "$new" out/hash
kirimasim-formal oneway_hash_formal 2 out/hash/oneway_hash_formal.sv out/hash/fork
kirimasim-formal-native oneway_hash_formal 2 out/hash/oneway_hash_formal.sv out/hash/native

python3 checks/packer_words.py "$old" "$new" out/words
for model in condition $(seq -f 'size_%g' 0 64); do
  kirimasim-formal packer_words 2 "out/words/$model.sv" "out/words/fork-$model"
  kirimasim-formal-native packer_words 2 "out/words/$model.sv" "out/words/native-$model"
done

python3 checks/packer_arrays.py "$old" "$uvm/2020.3.2-p127compat/src" out/arrays
for model in $(seq -f 'word_%g' 0 64) $(seq -f 'array_%g' 0 136) $(seq -f 'fill_%g' 0 136); do
  kirimasim-formal packer_arrays 2 "out/arrays/$model.sv" "out/arrays/fork-$model"
done
for model in $(seq -f 'word_%g' 0 64) $(seq -f 'array_%g' 0 136); do
  kirimasim-formal-native packer_arrays 2 "out/arrays/$model.sv" "out/arrays/native-$model"
done

python3 checks/glob_match.py "$old" "$new" out/match_compat.sv
python3 checks/glob_match.py "$uvm/2020.3.2-n117fix/src" "$uvm/2020.3.2-p120fix/src" out/match_fix.sv
verilator --binary -O3 -Wno-fatal -Wno-lint --timescale 1ns/1ps --top-module glob_match \
  "+incdir+$new" out/match_compat.sv --Mdir out/match_compat
verilator --binary -O3 -Wno-fatal -Wno-lint --timescale 1ns/1ps --top-module glob_match \
  -DKIRIMA_UVM_FIX_GLOB_PLUS "+incdir+$new" out/match_fix.sv --Mdir out/match_fix
for mode in compat fix; do
  "out/match_$mode/Vglob_match" +EXPR=5 +TEXT=5 +RANDOM=4000000
done

for lib in 2020.3.2 2020.3.2-p120compat 2020.3.2-n117fix 2020.3.2-p120fix; do
  "$KIRIMASIM" --timescale=1ns/1ps --top=packer_words_controls "+incdir+$uvm/$lib/src" \
    -DUVM_NO_DPI "$uvm/$lib/src/uvm_pkg.sv" checks/packer_words_controls.sv
  "$KIRIMASIM" --timescale=1ns/1ps --top=oneway_hash_sim "+incdir+$uvm/$lib/src" \
    -DUVM_NO_DPI "$uvm/$lib/src/uvm_pkg.sv" out/hash/oneway_hash_sim.sv
done
for lib in 2020.3.2 2020.3.2-p127compat 2020.3.2-n117fix 2020.3.2-p127fix; do
  for define in DEFAULT_SIZES UVM_PACKER_MAX_BYTES=515 UVM_MAX_STREAMBITS=100; do
    "$KIRIMASIM" --timescale=1ns/1ps --top=packer_arrays_controls "+incdir+$uvm/$lib/src" \
      -DUVM_NO_DPI "-D$define" "$uvm/$lib/src/uvm_pkg.sv" checks/packer_arrays_controls.sv
  done
done
python3 checks/compat_probe.py "$uvm/2020.3.2" "$uvm/2020.3.2-p120compat" --kirimasim "$KIRIMASIM"
python3 checks/compat_probe.py "$uvm/2020.3.2-n117fix" "$uvm/2020.3.2-p120fix" --kirimasim "$KIRIMASIM"
python3 tools/measure_load.py "$uvm/2020.3.2" "$uvm/2020.3.2-p120compat" "$uvm/2020.3.2-p127compat" --kirimasim "$KIRIMASIM"
```

Every formal model has to report `BOUNDED_SAFE`, and the comparisons have to
print `differences 0`. The controls print the same lines for the first two
libraries and for the last two.
