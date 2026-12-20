# M1 checks for field operation flags

[日本語](README.ja.md) · [M1 plan](../docs/development-plan.md#what-m1-should-show) · [Full comparison](../docs/failures.md#comparing-a-modified-build)

Use two checks for the same change. The formal model checks the decision to
report an error. The simulation calls the actual library and observes the
error count and reuse after `flush()`. Both are separate from the 2,829 tests.

## Expected difference

For 5.7.2.2, select any subset of COPY, COMPARE, PRINT, RECORD, PACK, UNPACK
and SET. The candidate B should report an error when at least two are set.
The [2020.3.2 predicate](../docs/development-plan.md#what-m1-should-show) in A
also requires COPY. The table gives predictions from the predicates.

| Operations selected | Combinations | Error on A | Error on B |
|---|---:|---|---|
| Zero or one | 8 | No | No |
| Multiple, including COPY | 63 | Yes | Yes |
| Multiple, excluding COPY | 57 | No | Yes |

## Check the model

[`field_op_flags.sv`](field_op_flags.sv) models the low 20 bits, including
the seven operations and `UVM_CHECK_FIELDS`. Higher bits and X/Z are outside
this model. Clearing the lowest set bit implements the one-hot test without
a system function. The reference independently adds the seven raw bits.

Run either command from the repository root with the corresponding executable
on PATH. Use a fresh output directory for each run. The commands target
[kirimasim-formal-native](https://github.com/kurochan001/kirimasim-formal-native/tree/1cecfc1441c5ddbf17314d57e6d51d0dad388bf1)
and [kirimasim-formal](https://github.com/kurochan001/kirimasim-formal/tree/5cca4536bf33f9ae9902353e4c453a467b581f0f).
Try native first. Multi-bit support is still a P2 goal for the fork.

```sh
mkdir -p out
kirimasim-formal-native field_op_flags 2 checks/field_op_flags.sv out/flags-native
kirimasim-formal field_op_flags 2 checks/field_op_flags.sv out/flags-fork
```

In each `report.json`, expect `ap_rule` and `ap_delta` to be `BOUNDED_SAFE`
and all four covers to be `COVERED`. The first assertion checks B against
the count. The second checks the exact set of inputs where A and B differ.
The covers exercise PACK + UNPACK, COPY + COMPARE, no operation and SET.
These are expected results. An unsupported input or inconclusive run leaves
the check open. The two samples check a stateless model. They say nothing
about the execution of UVM classes.

## Check the library

Start with the [prepared suite](../docs/failures.md#reproduction) and the
`SUITE` and `KIRIMASIM` paths from that procedure. From the Kirima UVM root,
run [the sweep](field_op_sweep.sv) on A. Run the second command for B once
the candidate fix is applied to a separate build named `2020.3.2-b1`.

```sh
run_field_op_sweep() {
  src="$SUITE/third_party/uvm/$1/src"
  shift
  "$KIRIMASIM" --timescale=1ns/1ps --top=field_op_sweep "+incdir+$src" \
    -DUVM_NO_DPI "$src/uvm_pkg.sv" checks/field_op_sweep.sv "$@"
}
run_field_op_sweep 2020.3.2 +EXPECT_OFFICIAL
run_field_op_sweep 2020.3.2-b1
```

The plusarg selects the predicted behavior and has no effect on the library.
For an unpatched B use `+EXPECT_OFFICIAL` too. The sweep repeats the 128
combinations with `UVM_CHECK_FIELDS` added, checks whether the error count
rises and reuses the object for RECORD each time. Expected UVM errors are
displayed. Require exit 0 and the final `UT:` line with `calls=256`,
`model_mismatches=0` and `rule_differences=114` on A or `0` on the fixed B.
`errors` counts the reports from the tested calls. The sweep lists any
individual call that raised more than one error.
Keep the two original tests for their specific reuse and diagnostic checks.

For a speed optimization, compare equal outputs of the original and optimized
logic, including untouched bits around a packed field. Measure speed, report
ordering and side effects in simulation. For a correction, state the intended
difference explicitly as above.
