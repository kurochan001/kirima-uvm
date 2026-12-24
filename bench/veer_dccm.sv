// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// The UVM testbench of the data memory of the VeeR EL2 core as one compilation
// unit. tools/measure_dccm.py runs it. The included files come from a clone of
// https://github.com/chipsalliance/Cores-VeeR-EL2 and are unchanged; this file
// only adds a test that takes the number of loops from +LOOPS=<count>.

`include "common_defines.vh"
`include "el2_def.sv"
`include "el2_pdef.vh"
`include "el2_mem_if.sv"
`include "beh_lib.sv"
`include "mem_lib.sv"

// The Makefile of the testbench also hides this macro from the memory.
`ifdef VERILATOR
  `define VEER_DCCM_VERILATOR
  `undef VERILATOR
`endif
`include "el2_lsu_dccm_mem.sv"
`ifdef VEER_DCCM_VERILATOR
  `define VERILATOR 1
`endif

`include "tbench_top.sv"

class dccm_loops_test extends mem_wr_rd_test;
  `uvm_component_utils(dccm_loops_test)
  function new(string name = "dccm_loops_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    void'($value$plusargs("LOOPS=%d", memtest.loops));
  endfunction
endclass
