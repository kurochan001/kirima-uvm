# C4 — Evaluation of the compatible build

[日本語](compatible-build.ja.md) · [C4 plan](development-plan.md#compatible-mode-stages) · [Loads](load.md) · [C0 checks](../checks/compat.md) · [Patches](../patches/README.md)

We compared the compatible build of 0001 to 0127 with Accellera UVM 2020.3.2
on two simulators. **Every output that we compared was the same. The build is
faster where a testbench looks up many settings or overrides, has many
subscribers or packs data, and no load became slower.** A testbench that does
little of this gains nothing that we could measure.

## What the build contains

The compatible build is UVM 2020.3.2 with the patches 0001 to 0127. The 117 fix
patches keep the official code unless a macro is set. The ten performance
patches, 0118 to 0127, replace code in both modes. They contain nothing for a
particular simulator and leave the DPI code alone.

Patches 0128 to 0135 are fixes that came later. They leave the preprocessed
source of the compatible build as it was, token by token, with all five sets of
DPI defines that [`compare_source.py`](../tools/compare_source.py) checks. So
the results on this page also hold for a compatible build of 0001 to 0135.

## Build it yourself

```sh
git clone https://github.com/kurochan001/kirima-uvm.git && cd kirima-uvm
SUITE="$PWD/out/kirimasim-uvm-tests"
git clone --no-checkout https://github.com/kurochan001/kirimasim-uvm-tests.git "$SUITE"
git -C "$SUITE" checkout --detach c033dfd97fdb4ce859d51c1c594e62e55d55aff4
(cd "$SUITE" && python3 tools/fetch_uvm.py)
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p127$mode" patches/00*.patch patches/010*.patch patches/011*.patch patches/012[0-7]*.patch
done
grep '"content_sha256"' "$SUITE"/out/2020.3.2-p127*.lock
```

We ran these commands on 25 December 2026 in an empty directory. Both trees were
the same as the ones that we tested. The lock of each build records a hash of
all its files:

| Mode | `content_sha256` |
|---|---|
| Compatible | `3c5c310cfd419f60b0ef70d2953ce8c53225a943edb0f06c5b65dee707aed630` |
| Fix | `2147b3936fa1b17521c558693e7feb34c1199ae58e19407d37e430b276f81553` |

## What we compared

Every row compares the compatible build with the official release. kirimasim
0.7.0 is the local build that the [suite results](failures.md) use, and 0.7.2 is
the public release for macOS. Verilator is 5.054.

| Comparison | Simulator | Extent | Differences |
|---|---|---|---:|
| Verdicts and recorded reasons of the [suite](failures.md#reproduction) | kirimasim 0.7.0 | 2,829 tests: 2,314 matches, 381 failures, 134 unsupported | 0 |
| Whole standard output of the suite | kirimasim 0.7.0 | 2,517 tests that print output, with the default seed and the seeds 1 and 73 | 0 |
| Whole standard output of the suite | kirimasim 0.7.2 | 2,519 tests that print output, with the default seed | 0 |
| Whole standard output of a sample | Verilator | 75 of the 2,252 tests that the suite runs on Verilator, every 30th in the order of their paths, with the seeds 1 and 73 | 0 |
| Whole standard output of the tests with DPI | Verilator | 20 tests of the command line, 38 of the access to HDL signals and 29 of the regular expressions, with the seeds 1 and 73. One HDL test fails with both libraries and runs with the seed 1 only | 0 |
| [Probe](../checks/compat.md#probe) of random states, object counts, wake-up order and calls to user hooks | All three | Default seed and the seeds 1 and 73 | 0 |
| [Formal models](../checks/fast-functions.md) of the hash and the packer | kirimasim-formal | Every input within the sizes of the models | 0 |
| [Random calls and controls](../checks/fast-state.md) of the stateful operations | kirimasim 0.7.0 and Verilator | Random calls with 12 seeds, three of them on Verilator | 0 |
| Line numbers of messages | – | Every changed file, checked by `prepare_build.py` | 0 |

## Time and memory

The table gives the median processor time of one operation in microseconds, from
five alternating runs (seven for config database sets) on macOS arm64 on 25
December 2026. kirimasim is the public release 0.7.2, because the local build of
0.7.0 contains assertions and [takes longer](simulator-costs.md). Other work ran
on the machine at the same time. **Bold** marks a time whose range does not
overlap that of the official release. [The loads](load.md#cost-of-one-operation)
and [the instructions and ranges](load.md#results-of-the-patches) are described
on their own page. Packing 8 bytes was too short to measure on kirimasim. A time
with `<` is the end of the range of an operation that was too short to tell from
the start of the simulation.

![Time relative to the official release on kirimasim and Verilator. The whole small testbench takes about as long as before. Six operations are faster in both modes; items, objections and registers change little.](diagrams/run-time.svg)

The diagram shows some of the loads relative to the official release, and the
table has all of them. [Another page](speedups.md) explains where the gains come
from.

| Load | Entries | kirimasim: official | Compatible | Fix | Verilator: official | Compatible | Fix |
|---|---:|---:|---:|---:|---:|---:|---:|
| Create a component and run its phases | 10 | 1,695 | **1,441** | **1,444** | 34.7 | 32.9 | 33.3 |
| | 100 | 1,556 | 1,278 | **1,270** | 34.1 | 31.9 | 32.8 |
| Pass one item to a driver | 1 | 219 | 208 | 230 | 5.61 | 5.23 | 5.35 |
| | 16 | 299 | 278 | 309 | 8.91 | **8.75** | 9.04 |
| One raise and drop | 2 | 224 | 206 | 229 | 4.04 | 4.09 | 4.38 |
| | 8 | 613 | 576 | 615 | 11.3 | 11.2 | 12.2 |
| Config database get | 1 | 44.2 | 38.6 | 41.2 | 1.99 | 1.95 | 1.97 |
| | 64 | 624 | **330** | **330** | 6.11 | **4.79** | **4.93** |
| The same, settings ending in `*` | 1 | 44.5 | 37.6 | 37.6 | 1.91 | 1.92 | 1.98 |
| | 64 | 616 | **352** | **344** | 5.92 | **5.52** | **5.42** |
| Config database set of a new scope | 1 | 488 | **< 257** | < 310 | 55.5 | **1.90** | **2.15** |
| | 2,000 | 3,874 | **< 227** | **< 176** | 103 | **1.96** | **2.27** |
| Create an object | 1 | 29.8 | 30.9 | 31.3 | 1.74 | 1.58 | 1.52 |
| | 64 | 549 | **226** | **221** | 4.30 | **2.92** | **2.76** |
| Suppressed message | 1 | 3.30 | 3.43 | 3.32 | 0.018 | 0.017 | 0.017 |
| Printed message | 1 | 69.6 | 69.9 | 70.1 | 2.27 | 2.22 | 2.27 |
| Write to an analysis port | 1 | 6.66 | 4.48 | 4.25 | 0.056 | 0.025 | 0.025 |
| | 8 | 47.9 | **33.2** | **32.7** | 0.893 | **0.142** | **0.143** |
| Pack and unpack a 32-bit value | 64 | 184 | **10.8** | **9.61** | 0.040 | 0.016 | 0.016 |
| Pack bits, copy the stream, unpack | 8 | – | – | – | 0.583 | < 1.58 | < 1.85 |
| | 256 | 25,446 | **2,990** | **2,828** | 9.05 | 5.30 | 6.23 |
| The same with bytes | 8 | – | – | – | 0.304 | < 0.750 | < 0.734 |
| | 256 | 14,738 | **962** | **950** | 6.43 | **1.01** | **0.988** |
| The same with ints | 8 | – | – | – | 0.344 | < 0.937 | < 0.975 |
| | 256 | 13,533 | **616** | **551** | 4.95 | **< 1.36** | **< 1.39** |
| The same with a wide field | 8 | – | – | – | 0.334 | < 0.607 | < 0.710 |
| | 256 | 12,299 | **496** | **451** | 8.10 | **< 1.07** | **< 1.09** |
| The same with a string | 8 | – | – | – | 0.225 | < 1.14 | < 0.986 |
| | 256 | 4,309 | **1,933** | **1,978** | 13.1 | 12.0 | 11.3 |
| Write and read one register | 1 | 1,398 | 1,400 | 1,527 | 31.7 | 31.3 | 32.7 |
| | 64 | 1,459 | 1,499 | 1,596 | 32.1 | 31.2 | 34.1 |
| Drive, observe and compare one random item | 10 | 514 | 522 | 560 | 8.94 | 9.37 | 10.1 |

On kirimasim the loads needed 243 MiB of memory with the official release, 246
MiB with the compatible build and 254 MiB with the fix build. On Verilator the
largest load needed 665, 665 and 683 MiB.

We also ran
[the testbench of the VeeR EL2 data memory](load.md#a-testbench-that-we-did-not-write),
which we did not write, with the released build of 0001 to 0135. The table gives
the time of a whole run against the official release in the same repetition: the
median and the range of seven.

| Simulator | Compatible | Fix |
|---|---:|---:|
| kirimasim 0.7.2 | 0.99 (0.94–1.06) | 1.05 (0.96–1.19) |
| Verilator 5.054 | 1.00 (0.93–1.06) | 1.06 (1.02–1.20) |

The compatible mode made no difference there, because the testbench does little
of what became faster. [The page of the fix build](fix-build.md#time) discusses
the fix mode.

## What we did not check

- Simulators other than kirimasim 0.7.0 and 0.7.2 and Verilator 5.054.
- The other 2,177 tests that the suite can run on Verilator.
- DPI on kirimasim, and the HDL access of commercial simulators.
- Defines of the library other than the defaults, `UVM_NO_DPI` and the sizes
  named on the [page of the packer](../checks/fast-functions.md).
- Large testbenches. The loads repeat one operation, and the only testbench that
  we did not write is small.
- Code that writes to members of the library which the standard does not define.
  The compatible mode
  [makes no promise](development-plan.md#decisions-to-make-first) for it.
- Times on a machine without other work.

Equal output in these tests does not show that every testbench behaves the same.
After preprocessing, the compatible mode of the
[archive that we distribute](../release/README.md) is the same code as this build.

## Reproduction

Use the commands [above](#build-it-yourself) first and set `KIRIMASIM` to the
absolute path of the simulator. Every comparison should exit 0.

```sh
KIRIMA_UVM="$PWD"; uvm="$SUITE/third_party/uvm"; lock="$SUITE/out/2020.3.2-p127compat.lock"
# Verdicts and reasons of all tests; the runners exit 1 because failures remain
(cd "$SUITE" && python3 tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 6 --timeout 900 --json out/official.json)
(cd "$SUITE" && python3 tools/run_with_uvm.py --lock "$lock" tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 6 --timeout 900 --json out/p127compat.json)
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/official.json" "$SUITE/out/p127compat.json"
# The whole output; add --seed 1 or --seed 73 after -- for the other seeds
python3 tools/full_output_uvm.py capture "$SUITE" -- --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-official" -j 6
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$lock" -- --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-p127compat" -j 6
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-official" "$SUITE/out/cap-p127compat"
# The tests with DPI and the sample on Verilator; -O0 shortens the C++ builds
export MAKEFLAGS="OPT_FAST=-O0 OPT_SLOW=-O0 OPT_GLOBAL=-O0"
for tests in runner=cmdline runner=hdl runner=regex every=30; do
  python3 tools/full_output_uvm.py capture-verilator "$SUITE" "--$tests" --seeds 1 73 -j 4 --output "$SUITE/out/vl-official-$tests"
  python3 tools/full_output_uvm.py capture-verilator "$SUITE" --lock "$lock" "--$tests" --seeds 1 73 -j 4 --output "$SUITE/out/vl-p127compat-$tests"
  for seed in 1 73; do
    python3 tools/full_output_uvm.py compare "$SUITE/out/vl-official-$tests/seed-$seed" "$SUITE/out/vl-p127compat-$tests/seed-$seed"
  done
done
unset MAKEFLAGS
# The probe and the times
python3 checks/compat_probe.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" --kirimasim "$KIRIMASIM"
python3 checks/compat_probe.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" --verilator verilator
python3 tools/measure_load.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" "$uvm/2020.3.2-p127fix" --kirimasim "$KIRIMASIM" --clock cpu_seconds
python3 tools/measure_load.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" "$uvm/2020.3.2-p127fix" --verilator verilator --scale 10 --clock cpu_seconds
```
