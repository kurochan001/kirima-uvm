# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""Exercise patch 0002 on temporary variants of the pinned MASK test."""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile

TOP = "test_rtl_field_frontdoor_write_preserves_unmodeled_byte"
# Width, LSB, payload, observed byte enables, full readback from initial 0xab5d.
CASES = (
    (8, 0, 0x43, 1, 0xAB43),
    (8, 8, 0x43, 2, 0x435D),
    (16, 0, 0x43, 3, 0x0043),
    (4, 4, 3, 1, 0xAB30),
    (4, 12, 3, 2, 0x305D),
    (8, 4, 0x43, 3, 0x0430),
    (2, 7, 3, 3, 0x0180),
)


def variant(source, width, lsb, payload):
    for old, new in (
        ("reg_word, 8, 8,", f"reg_word, {width}, {lsb},"),
        ("'hc7,", "'h0,"),
        ("'h43, UVM_FRONTDOOR", f"'h{payload:x}, UVM_FRONTDOOR"),
    ):
        if source.count(old) != 1:
            raise ValueError(f"Check pinned suite revision, expected one occurrence of {old}")
        source = source.replace(old, new)
    return source


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("suite", type=Path)
    parser.add_argument("uvm_src", type=Path)
    parser.add_argument("--kirimasim", default="kirimasim")
    args = parser.parse_args()
    source = (args.suite / "tests/u18" / f"{TOP}.sv").read_text(encoding="utf-8")
    failed = 0
    with tempfile.TemporaryDirectory() as tmp:
        test = Path(tmp) / f"{TOP}.sv"
        for width, lsb, data, mask, word in CASES:
            test.write_text(variant(source, width, lsb, data), encoding="utf-8")
            run = subprocess.run(
                [args.kirimasim, "--timescale=1ns/1ps", f"+incdir+{args.uvm_src}",
                 "-DUVM_NO_DPI", args.uvm_src / "uvm_pkg.sv", test],
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=900,
            )
            expected = [
                "UT: field eligible 1 initial mirror 0",
                f"UT: write ok 1 mask {mask:x} high data {data << lsb >> 8:x} mirror {data:x}",
                f"UT: read ok 1 data {word:x} reads 1 writes 1 mirror {data:x}",
            ]
            actual = [line for line in run.stdout.splitlines() if line.startswith("UT:")]
            clean = all(re.search(rf"^{level} *: *0 *$", run.stdout, re.M)
                        for level in ("UVM_ERROR", "UVM_FATAL"))
            ok = run.returncode == 0 and clean and actual == expected
            print(f"[{lsb + width - 1}:{lsb}] {'PASS' if ok else 'FAIL'}")
            if not ok:
                failed += 1
                print("Expected", expected)
                print(run.stdout if not clean or run.returncode else actual)
    return int(failed != 0)


if __name__ == "__main__":
    raise SystemExit(main())
