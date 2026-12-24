// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0010 (HDL-API). Built without a define, the controls use
// the constructor with a name, set_slices and get_slices of IEEE 1800.2-2020
// 17.2.3.3, which only the fix-mode build has. Built with -DHDL_API_MEMBERS,
// they use the constructor without arguments and the public slices array
// instead, which every build has. The fix mode should print the same lines
// through the methods as the official release prints through the array.

`include "uvm_macros.svh"

`ifdef HDL_API_MEMBERS
`define HDL_API_NEW(name) new()
`define HDL_API_SET(c, t) c.slices = t
`define HDL_API_GET(c, t) t = c.slices
`else
`define HDL_API_NEW(name) new(name)
`define HDL_API_SET(c, t) c.set_slices(t)
`define HDL_API_GET(c, t) c.get_slices(t)
`endif

module hdl_api_controls;
  import uvm_pkg::*;

  function automatic string show(uvm_hdl_path_slice t[]);
    string s = $sformatf("%0d", t.size());
    foreach (t[i]) s = $sformatf("%s %s@%0d+%0d", s, t[i].path, t[i].offset, t[i].size);
    return s;
  endfunction

  function automatic string read(uvm_hdl_path_concat c);
    uvm_hdl_path_slice t[];
    `HDL_API_GET(c, t);
    return show(t);
  endfunction

  initial begin
    automatic uvm_hdl_path_concat c = `HDL_API_NEW("c");
    automatic uvm_hdl_path_concat peer = `HDL_API_NEW("peer");
    uvm_hdl_path_slice t[], got[];
    uvm_hdl_path_concat paths[$];
    automatic uvm_reg r = new("r", 16, UVM_NO_COVERAGE);

    $display("UT: new %s", read(c));

    t = new[2];
    t[0] = '{"r_hi", 8, 8};
    t[1] = '{"r_lo", 0, 8};
    `HDL_API_SET(c, t);
    `HDL_API_SET(peer, t);
    $display("UT: set %s", read(c));

    t[0].path = "changed_input";
    `HDL_API_GET(c, got);
    got[1].path = "changed_output";
    $display("UT: copies %s", read(c));

    c.add_slice('{"r_x", 16, 4});
    $display("UT: add_slice %s peer %s", read(c), read(peer));

    t = new[1];
    t[0] = '{"r_all", -1, -1};
    `HDL_API_SET(c, t);
    $display("UT: replace %s peer %s", read(c), read(peer));

    t = new[0];
    `HDL_API_SET(c, t);
    c.add_path("r_tail", 0, 16);
    $display("UT: empty then add_path %s", read(c));

    t = new[2];
    t[0] = '{"q_hi", 8, 8};
    t[1] = '{"q_lo", 0, 8};
    r.add_hdl_path(t, "RTL");
    r.get_hdl_path(paths, "RTL");
    $display("UT: register %0d %s", paths.size(), read(paths[0]));
  end
endmodule
