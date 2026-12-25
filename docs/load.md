# C1 loads and what to speed up

[日本語](load.ja.md) · [C1 plan](development-plan.md#compatible-mode-stages) · [Performance](performance.md) · [Work list](../TODO.md)

We measured thirteen small loads to choose where the compatible mode should
start. **The config database, the factory, sequencer arbitration and analysis
ports cost much more as entries are added. One hash function takes about half
of the instructions of creating a component. Reporting has no concentrated
cost.**

The choice is based on Accellera UVM 2020.3.1. In 2020.3.2 the instruction
counts grow with the entries in the same way and the same functions take most of
them, so the targets stay. Times on a steady host are not measured yet. Patches
0118 to 0127 made all eight targets faster: see
[the results](#results-of-the-patches),
[the functions](../checks/fast-functions.md) and
[the stateful operations](../checks/fast-state.md).

## How we measure

[`uvm_load.sv`](../bench/uvm_load.sv) selects a load with `+LOAD`, the number
of operations with `+N` and the number of entries to search or walk with `+M`.
The design is the same for every load. [`measure_load.py`](../tools/measure_load.py)
subtracts two runs that differ only in the number of operations and divides by
the difference, which gives the cost of one operation. Compilation, start and
end cancel out.

| Measure | What it is | Use |
|---|---|---|
| Instructions | Instructions that the kirimasim VM ran (`vm.instrs` of `--stats=json`) | The same in every run of a condition, so it shows small changes. One instruction can stand for much work, such as joining strings |
| Time | Difference of the median wall-clock times, with the widest range that the samples allow | The final decision. Measure on a steady host with nothing else running |

With several libraries, the tool alternates between them and also requires the
same whole output for each condition. It exits with status 1 when an output
differs.

```sh
python3 tools/measure_load.py "$SUITE/third_party/uvm/2020.3.2" \
  "$SUITE/third_party/uvm/2020.3.2-c0compat" --kirimasim "$KIRIMASIM" --json out/load.json
```

With `--verilator` the tool builds the loads once for each library with
Verilator and gives only times. One operation is much shorter there, so
`--scale` multiplies the numbers of operations. `--kirimasim NAME=PATH` can be
repeated to measure every library on several builds of kirimasim.

The [Load](../.github/workflows/load.yml) workflow measures the official
release and the compatible-mode build. It is started by hand and has not
succeeded yet, because accellera.org did not give the archive to the runner.

## Cost of one operation

We measured on 24 December 2026 with five runs on a cloud virtual machine
(Intel Xeon 2.10 GHz, 2 CPUs, Ubuntu 24.04.5). The simulator is the
[baseline commit](https://github.com/kurochan001/kirimasim/commit/1e4bf8f73a0c08eca301e146588d5ddc4b082501)
of kirimasim 0.7.0, built with GCC 13.3 without Z3 and DPI. We used
`UVM_NO_DPI` and the default seed. The instruction counts were the same in all
five runs. The times varied widely and give only the order of magnitude.

We counted the instructions of 2020.3.2 on 25 December 2026 on macOS arm64 with
the same commit of kirimasim.

| Load | Operation | Entries | Instructions, 2020.3.1 | Instructions, 2020.3.2 | Median time, 2020.3.1 (µs) | What the entries are |
|---|---|---:|---:|---:|---:|---|
| `hier` | Create one component and run all phases | 10 | 42,718 | 42,696 | 3,500 | Components in a group |
| | | 100 | 39,406 | 39,384 | 4,200 | |
| `item` | Pass one item | 1 | 2,559 | 2,599 | 350 | Competing sequences |
| | | 16 | 5,049 | 5,089 | 580 | |
| `objection` | One raise and drop | 2 | 3,257 | 3,257 | 300 | Levels of hierarchy |
| | | 8 | 8,927 | 8,927 | 1,200 | |
| `config_get` | One get | 1 | 1,271 | 1,271 | 70 | Settings of the same name, no wildcard |
| | | 64 | 41,637 | 41,637 | 1,100 | |
| `config_glob` | One get | 1 | 1,287 | 1,287 | 160 | Settings of the same name ending in `*` |
| | | 64 | 41,653 | 41,653 | 1,300 | |
| `config_set` | One set of a new scope | 1 | 18,127 | 18,127 | 900 | Earlier settings of the same name; the measurement adds 490 |
| | | 2,000 | 146,063 | 146,063 | 11,000 | |
| `factory` | One create | 1 | 272 | 386 | 20 | Overrides of other types, plus one |
| | | 64 | 10,226 | 10,340 | 940 | |
| `report_off` | One suppressed message | 1 | 68 | 68 | 9 | |
| `report_on` | One printed message | 1 | 922 | 922 | 130 | |
| `analysis` | One write | 1 | 120 | 120 | 10 | Connected subscribers |
| | | 8 | 1,219 | 1,219 | 120 | |
| `pack` | Pack and unpack one 32-bit value | 64 | 1,493 | 1,493 | 320 | Values in a batch |
| `reg` | Write and read one register | 1 | 14,686 | 15,248 | 2,700 | Registers in the map |
| | | 64 | 14,686 | 15,248 | 2,700 | |
| `env` | Drive, observe and compare one random item | 10 | 5,209 | 5,319 | 1,300 | Items per objection |

- Each extra entry adds about 640 instructions to a config database get, 64 to a set and 160 to a factory create per override.
- A wildcard hardly changes the cost of a get. With `UVM_NO_DPI` both forms run the same matching loop.
- `env` has a fixed cost of about 2.18 million instructions, as much as about 420 items. The fixed cost dominates a short test and the cost per item a long one.
- Of the 1.3 to 2.6 seconds that `env` takes, about 1.2 seconds is a fixed cost that includes compilation. A faster library does not reduce it.

## Breakdown

We temporarily changed the kirimasim VM to count the calls, instructions and
own time of each function. That change is not published. The shares of own time
include the cost of counting, which inflates small functions that are called
often.

| Load | Functions | Calls per operation | Share of instructions | Share of own time |
|---|---|---:|---:|---:|
| `hier` (100) | `uvm_oneway_hash` | 2.0 | 47% | 12% |
| | `uvm_phase::get_domain` | 75.8 | 12% | 7% |
| | `uvm_task_phase::m_traverse` | 52.5 | 9% | 13% |
| | `uvm_create_random_seed` | 22.2 | 4% | 7% |
| `item` (1) | `uvm_callbacks#(uvm_event)::get_all` | 4.0 | 11% | 5% |
| | `uvm_sequencer_base::grant_queued_locks` | 3.0 | 8% | 3% |
| `item` (16) | `uvm_sequencer_base::grant_queued_locks` | 3.0 | 34% | 10% |
| `objection` (8) | `m_raise`, `m_drop` and `m_forked_drain` together | 36.0 | 28% | 24% |
| | Three callback lookup functions together | 84.0 | 17% | 13% |
| `config_get` (64) | `uvm_re_match` | 64.0 | 88% | 60% |
| | `uvm_resource_pool::lookup_name` | 1.0 | 8% | 20% |
| `config_set` (2,000) | `set_scope`, `set_precedence` and `set_priority_queue` together | 3.0 | 99% | 100% |
| `factory` (64) | Five functions that walk the overrides together | 253.0 | 86% | 80% |
| `report_on` | `compose_report_message`, the largest | 1.0 | 10% | 10% |
| `analysis` (8) | `uvm_port_base::get_if` | 8.0 | 63% | 49% |
| `pack` | `pack_field_int` and `unpack_field_int` together | 2.0 | 96% | 98% |
| `reg` | `uvm_reg_map::do_bus_access`, the largest | 4.0 | 10% | 5% |
| `env` | Expanded field macros, the largest | 2.0 | 7% | 4% |

On 25 December 2026 we repeated the count of instructions with 2020.3.2 and
again did not publish the changed VM. Every share of instructions in the table
is within two percentage points. In 2020.3.2 `get_domain` of phases and
components together takes the 12 percent.

## Targets

Functions come first and stateful operations second, each ordered by how
concentrated the cost is and how often the situation arises. The effects are
hypotheses until each patch is measured.

| Order | Target | Class | Where it helps | How to show it matches the official release |
|---:|---|---|---|---|
| 1 | Table-driven `uvm_oneway_hash` | Function | Start of environments with many components | Equivalence check, recording the limit on string length |
| 2 | `uvm_re_match` without DPI: compare strings when the scope has no special characters | Function | Gets with many settings of the same name | Equivalence check at bounded lengths and random strings |
| 3 | Packing and unpacking | Function | Environments that pack and unpack often | Equivalence check. See the [preliminary experiment](performance.md#preliminary-32-bit-packer-experiment) |
| 4 | Walking subscribers through `uvm_port_base::get_if` | Stateful | Analysis ports with many subscribers | Whole-output comparison and controls that change connections |
| 5 | The three scans of a config database set | Stateful | Hundreds of settings of the same name or more | Differential tests of API calls and controls for precedence |
| 6 | Walking the factory overrides | Stateful | Many overrides together with many creates | Differential tests of API calls and comparison of `print` |
| 7 | Early returns in `grant_queued_locks` and the event callback lookup when nothing is there | Stateful | Tests with many items | All arbitration modes and controls for wake-up order |
| 8 | Repeated `get_domain` and similar lookups while walking phases | Stateful | Start of environments with many components | Hook logs and controls with several domains |

**Later.**

- Reporting. A suppressed message costs 68 instructions, and the cost of a printed one is spread thinly over many functions. We had expected reporting to be a good target, but the measurement shows no concentrated cost.
- Printing. A transaction with 25 rows takes about 19,000 instructions, but they are spread over calls that a testbench can override, so the compatible mode has to keep them.
- Objections and register operations. Their cost is spread out, and little of it can go without changing forks or waits.

**What to expect at most.** The largest function of `env` takes 7%. Removing
the two functions of target 7, the walk over the overrides and the seed
calculation entirely would save about 15% of the instructions. A large
reduction of the cost per item in a small environment needs
[cooperation with the simulator](development-plan.md#how-to-speed-things-up).

## Results of the patches

The table compares the official release 2020.3.2 with the compatible-mode build
of 0001 to 0127. The instructions are those of the kirimasim VM. The times are
processor times of Verilator 5.054 with `-O3` in five alternating runs on macOS
arm64, measured on 25 December 2026. For the pack loads we used a scale of 100
and for the others 10. Both simulators printed the same output with both
libraries for every load. The five loads that copy a stream came with
[0127](../checks/fast-functions.md#arrays-wide-fields-and-strings); their
entries are bytes.

| Load | Entries | Instructions, official | Instructions, 0001 to 0127 | Verilator, official (µs) | Verilator, 0001 to 0127 (µs) |
|---|---:|---:|---:|---:|---:|
| Create a component and run its phases | 10 | 42,696 | 21,343 | 34.00 (32.80–51.85) | 34.14 (29.54–53.36) |
| | 100 | 39,384 | 19,660 | 34.34 (32.23–48.25) | 32.18 (28.44–48.43) |
| Pass one item to a driver | 1 | 2,599 | 2,287 | 5.36 (5.23–6.31) | 5.21 (4.90–6.16) |
| | 16 | 5,089 | 4,057 | 8.94 (8.78–10.70) | 8.69 (8.37–10.30) |
| One raise and drop | 2 | 3,257 | 3,257 | 4.10 (3.85–4.49) | 4.06 (3.86–4.44) |
| | 8 | 8,927 | 8,927 | 11.19 (10.90–12.37) | 11.20 (10.99–11.93) |
| Config database get | 1 | 1,271 | 662 | 1.81 (1.72–2.06) | 1.82 (1.68–1.99) |
| | 64 | 41,637 | 7,403 | 6.00 (5.88–6.41) | 4.89 (4.77–5.40) |
| The same, settings ending in `*` | 1 | 1,287 | 732 | 1.94 (1.66–2.03) | 1.89 (1.76–2.06) |
| | 64 | 41,653 | 8,355 | 6.09 (5.95–6.34) | 5.70 (5.41–5.93) |
| Config database set of a new scope | 1 | 18,127 | 1,770 | 55.07 (54.25–66.06) | 1.81 (1.63–2.07) |
| | 2,000 | 146,063 | 1,797 | 101.1 (96.8–121.1) | 1.9 (1.4–2.1) |
| Create an object | 1 | 386 | 387 | 1.67 (1.56–1.87) | 1.57 (1.43–1.59) |
| | 64 | 10,340 | 5,994 | 4.24 (4.13–4.42) | 2.80 (2.68–3.12) |
| Suppressed message | 1 | 68 | 68 | 0.017 (0.016–0.018) | 0.017 (0.016–0.018) |
| Printed message | 1 | 922 | 922 | 2.09 (2.05–2.16) | 2.08 (1.97–2.27) |
| Write to an analysis port | 1 | 120 | 117 | 0.056 (0.050–0.065) | 0.024 (0.020–0.029) |
| | 8 | 1,219 | 719 | 0.863 (0.859–0.900) | 0.142 (0.138–0.145) |
| Pack and unpack a 32-bit value | 64 | 1,493 | 159 | 0.038 (0.035–0.040) | 0.015 (0.013–0.017) |
| Pack bits, copy the stream, unpack | 8 | 7,554 | 9,099 | 0.533 (0.490–0.609) | 0.346 (0.272–0.408) |
| | 256 | 164,290 | 192,898 | 8.42 (8.14–8.71) | 5.15 (4.78–5.42) |
| The same with bytes | 8 | 4,951 | 1,557 | 0.302 (0.288–0.345) | 0.154 (0.110–0.172) |
| | 256 | 135,895 | 30,759 | 5.67 (5.40–5.93) | 0.96 (0.94–1.00) |
| The same with ints | 8 | 4,183 | 741 | 0.326 (0.277–0.392) | 0.089 (0.080–0.136) |
| | 256 | 123,223 | 12,459 | 5.29 (4.60–6.07) | 0.48 (0.43–0.50) |
| The same with a wide field | 8 | 3,129 | 424 | 0.333 (0.298–0.356) | 0.090 (0.084–0.153) |
| | 256 | 92,409 | 5,818 | 7.93 (7.91–8.01) | 0.41 (0.35–0.51) |
| The same with a string | 8 | 1,972 | 1,743 | 0.244 (0.185–0.269) | 0.239 (0.170–0.254) |
| | 256 | 38,180 | 34,913 | 11.34 (11.01–11.56) | 10.67 (10.61–11.56) |
| Write and read one register | 1 | 15,248 | 14,630 | 29.10 (28.50–29.83) | 29.41 (28.37–30.24) |
| | 64 | 15,248 | 14,630 | 29.64 (28.28–30.11) | 28.62 (27.52–30.35) |
| Drive, observe and compare one random item | 10 | 5,319 | 4,985 | 9.00 (8.83–9.42) | 8.76 (8.71–8.89) |

On Verilator a set of a new scope, a get among 64 settings, writes, a create
with 63 overrides and packing are clearly faster. Its gains differ from the
instructions of kirimasim: a write to 8 subscribers takes a sixth of the time,
but a get among 64 settings still takes four fifths. For components, items,
objections, registers, messages, strings and the small environment the ranges
overlap, so we found no gain there.

```sh
python3 tools/measure_load.py "$SUITE/third_party/uvm/2020.3.2" \
  "$SUITE/third_party/uvm/2020.3.2-p127compat" --verilator verilator \
  --scale 10 --clock cpu_seconds
```

## A testbench that we did not write

The [VeeR EL2 core](https://github.com/chipsalliance/Cores-VeeR-EL2) of CHIPS
Alliance has a
[UVM testbench](https://github.com/chipsalliance/Cores-VeeR-EL2/tree/072538a7c6bec4c424548c73eaadad718146a946/testbench/uvm/mem)
for its data memory, with a driver, a monitor and a scoreboard. Each loop writes
and reads one random address, prints two transactions as tables and ten
messages. We used commit `072538a7` unchanged;
[`veer_dccm.sv`](../bench/veer_dccm.sv) only adds a test with an adjustable
number of loops.

We measured the released build, 0001 to 0135, in both modes on 26 December 2026.
[`measure_dccm.py`](../tools/measure_dccm.py) compares runs of 100 and 1,100
loops on kirimasim 0.7.2 and of 1,000 and 21,000 loops on Verilator 5.054, seven
times each with `--clock cpu_seconds`. "Whole run" has the larger number of
loops. "Ratio" divides it by the run of the official release in the same
repetition and gives the median and the range. Other work ran on the machine and
changed the times from one repetition to the next, so the ratio tells more than
the seconds.

| Simulator | Library | Build (s) | Start: instructions | Start (s) | One loop: instructions | One loop (µs) | Whole run (s) | Ratio | Peak memory (MiB) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| kirimasim | Official | – | 1,551,956 | 0.70 | 26,724 | 2,944 (2,527–3,341) | 3.94 | 1 | 245 |
| | Compatible | – | 857,013 | 0.72 | 26,278 | 3,085 (2,566–3,228) | 4.11 | 0.99 (0.94–1.06) | 248 |
| | Fix | – | 862,518 | 0.80 | 26,979 | 3,266 (2,511–3,413) | 4.39 | 1.05 (0.96–1.19) | 257 |
| Verilator | Official | 72 | – | – | – | 107.8 (60.5–130.9) | 2.28 | 1 | 404 |
| | Compatible | 119 | – | – | – | 114.3 (60.3–130.1) | 2.40 | 1.00 (0.93–1.06) | 404 |
| | Fix | 117 | – | – | – | 125.5 (63.6–136.0) | 2.64 | 1.06 (1.02–1.20) | 417 |

The test passed, and all three libraries printed the same output on each
simulator.

- **Compatible mode: we found no gain in time.** The start needs 45 percent
  fewer instructions, but most of its time on kirimasim is compilation. One loop
  needs only 1.7 percent fewer. Messages take a third of the instructions and
  printing about 30 percent, which the patches leave as they are. The testbench
  has one subscriber, few settings and no overrides, and it packs nothing.
- **Fix mode: the run took 5 percent longer on kirimasim and 6 percent on
  Verilator**, as the median. On Verilator it was longer in each of the seven
  repetitions, on kirimasim not in all. One loop needs 1 percent more
  instructions.

Three earlier measurements of 0001 to 0127 on kirimasim gave ratios of 0.97 to
1.02 for the compatible and 0.99 to 1.06 for the fix mode. On Verilator the
start is too short to measure. Each library was built once while other work ran,
so the build times do not compare the libraries.

```sh
git clone https://github.com/chipsalliance/Cores-VeeR-EL2.git "$VEER"
git -C "$VEER" checkout 072538a7c6bec4c424548c73eaadad718146a946
RV_ROOT="$VEER" BUILD_PATH="$PWD/out/veer" \
  perl "$VEER/configs/veer.config" -snapshot=verilator-uvm -fpga_optimize=0
python3 tools/measure_dccm.py "$SUITE/third_party/uvm/2020.3.2" \
  "$SUITE/third_party/uvm/2020.3.2-p135compat" \
  "$SUITE/third_party/uvm/2020.3.2-p135fix" --veer "$VEER" \
  --snapshot out/veer --clock cpu_seconds --runs 7 --kirimasim "$KIRIMASIM"
```

The [compatible](compatible-build.md#build-it-yourself) and the
[fix build](fix-build.md#reproduction) come from `prepare_build.py` with every
patch. For the second simulator use `--verilator verilator --loops 1000 21000`.

## Limits

- The times are from 2020.3.1 on a virtual machine. We have not measured 2020.3.2 on a steady host.
- Instructions describe only the kirimasim VM. The breakdown differs in another simulator, and we have no breakdown for Verilator.
- The results are for `UVM_NO_DPI`. With DPI, target 2 uses the regular expressions of C.
- The peak resident memory was about 246 MiB for every load. Compilation uses more than the runs, so differences between loads do not show.
- The kirimasim build of these tables contains assertions, and [its times are longer](simulator-costs.md#the-local-build-contains-assertions) than those of the public releases. [The evaluation of the compatible build](compatible-build.md#time-and-memory) gives times on a public release.
- `env` is a small environment of our own, and the testbench of the data memory is small too. The shares in a large testbench are not measured.
