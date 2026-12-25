# What the simulator contributes

[日本語](simulator-costs.ja.md) · [Loads](load.md) · [Compatible build](compatible-build.md) · [Performance](performance.md#separating-library-and-simulator-effects) · [Work list](../TODO.md#c1c3-speedups)

We measured the library and the simulator separately: the official release and
the compatible build of 0001 to 0127, each on the public releases 0.7.0 and
0.7.2 of kirimasim. **The library patches gain the same on both releases, and
the newer release changes little for these loads.** For short runs, saving the
compiled design helps more than either.

## Four configurations

The table gives the median processor time of one operation in microseconds, from
five alternating runs (seven for config database sets) on macOS arm64 on 25
December 2026. Other work ran on the machine at the same time. **Bold** marks a
time whose range does not overlap that of ①. A time with `<` is the end of the
range of an operation that was too short to tell from the start of the
simulation.

| Load | Entries | ① Official, 0.7.0 | ② Official, 0.7.2 | ③ Compatible, 0.7.0 | ④ Compatible, 0.7.2 |
|---|---:|---:|---:|---:|---:|
| Create a component and run its phases | 10 | 1,714 | 1,695 | **1,427** | **1,441** |
| | 100 | 1,546 | 1,556 | **1,260** | 1,278 |
| Pass one item to a driver | 1 | 208 | 219 | 205 | 208 |
| | 16 | 310 | 299 | 287 | 278 |
| One raise and drop | 2 | 227 | 224 | 216 | 206 |
| | 8 | 640 | **613** | 630 | 576 |
| Config database get | 1 | 43.7 | 44.2 | 38.2 | 38.6 |
| | 64 | 701 | **624** | **334** | **330** |
| The same, settings ending in `*` | 1 | 48.8 | 44.5 | 45.7 | 37.6 |
| | 64 | 692 | **616** | **362** | **352** |
| Config database set of a new scope | 1 | 561 | 488 | **< 281** | **< 257** |
| | 2,000 | 4,272 | 3,874 | **< 167** | **< 227** |
| Create an object | 1 | 32.6 | 29.8 | 30.9 | 30.9 |
| | 64 | 564 | 549 | **235** | **226** |
| Suppressed message | 1 | 3.46 | 3.30 | 3.32 | 3.43 |
| Printed message | 1 | 70.5 | 69.6 | 68.0 | 69.9 |
| Write to an analysis port | 1 | 4.54 | 6.66 | 3.79 | 4.48 |
| | 8 | 48.4 | 47.9 | **32.9** | **33.2** |
| Pack and unpack a 32-bit value | 64 | 185 | 184 | **9.68** | **10.8** |
| Write and read one register | 1 | 1,453 | 1,398 | 1,480 | 1,400 |
| | 64 | 1,494 | 1,459 | 1,465 | 1,499 |
| Drive, observe and compare one random item | 10 | 550 | 514 | 552 | 522 |

- **Library only, ① to ③:** the same operations become faster as in
  [the evaluation](compatible-build.md#time-and-memory).
- **Simulator only, ① to ②:** loads above 100 µs took 0.87 to 1.05 times as
  long, and used 0 to 4 percent fewer instructions of the VM.
- **Both, ① to ④:** the gain is that of the library. With the compatible build,
  0.7.2 took 0.91 to 1.02 times as long as 0.7.0, and no ranges were apart.

## Saving the compiled design

A run of a small load spends most of its time before the simulation starts.
kirimasim can write the compiled design to a file and start from it. For ten
repetitions of `env` on 0.7.2 the median processor time of seven runs was:

| Library | From source | From the saved design |
|---|---:|---:|
| Official release | 0.675 s | 0.322 s |
| Compatible build | 0.697 s | 0.317 s |

The instruction counts were the same. For 18 loads with both libraries and the
seeds 1 and 73, the standard output was the same too, except for the way in
which the paths of source files are printed. The file takes 48 MB. It pays off
when the same build runs many times with different seeds or plusargs, and it has
to be written again after every change of the source.

## Where the time goes

We sampled nine loads with the compatible build on 0.7.2. Between 14 and 30
percent of the samples were in functions that read and write the fields of
objects, and 4 to 7 percent in copying and clearing memory. Functions without a
name, which include the interpreter, took 30 to 44 percent. The tool did not
list the rest. No single function of the simulator stood out that a change of
the library could avoid.

`--tier=native` made no difference for the load of an analysis port: the VM
executed the same number of instructions in about the same time.

## The local build contains assertions

The [suite results](failures.md) and the [older tables](load.md) use a local
build of 0.7.0 (SHA-256 starting with `fccb8b97`). It contains assertions, which
the public releases leave out. In three loads it took 1.6 to 2.0 times as long
as the public releases, while the instruction counts differed by less than 3
percent. Instructions from the older tables therefore still hold, but compare
times only within one build.

## Limits

- We changed nothing in kirimasim. The two releases differ in many ways, and we
  did not look for the cause of small differences.
- The times come from a machine that other work shared. We have no times from a
  steady host.
- The samples come from one run of each load, and the public releases name only
  a part of their functions.
- We saved only our own load, without DPI.

## Reproduction

Build the libraries as described for the
[compatible build](compatible-build.md#build-it-yourself) and set
`uvm="$SUITE/third_party/uvm"`.

```sh
# KIRIMASIM070 and KIRIMASIM072 are the paths of the two public releases
python3 tools/measure_load.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" --kirimasim "0.7.0=$KIRIMASIM070" --kirimasim "0.7.2=$KIRIMASIM072" --clock cpu_seconds
# The saved design; the plusargs choose the load as before
src="$uvm/2020.3.2-p127compat/src"
"$KIRIMASIM072" --timescale=1ns/1ps --top=uvm_load "+incdir+$src" -DUVM_NO_DPI --dump-sir=1 "$src/uvm_pkg.sv" bench/uvm_load.sv > /tmp/uvm_load.sir
time "$KIRIMASIM072" --timescale=1ns/1ps --top=uvm_load "+incdir+$src" -DUVM_NO_DPI "$src/uvm_pkg.sv" bench/uvm_load.sv +LOAD=env +M=10 +N=10
time "$KIRIMASIM072" --load-sir=/tmp/uvm_load.sir +LOAD=env +M=10 +N=10
```
