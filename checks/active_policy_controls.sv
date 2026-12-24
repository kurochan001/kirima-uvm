// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0011 (ACTIVE-POLICY). Each user hook records the object
// that the policy reports as active, which every build has. Built without a
// define, the hooks also record the policy that the object reports as active
// and the stack is checked before and after each operation, which needs the
// fix mode. Built with -DACTIVE_POLICY_OFFICIAL, they record only the first
// part, so the official release and the fix-mode build can be compared.

`include "uvm_macros.svh"

module active_policy_controls;
  import uvm_pkg::*;

  string seen[$];

  function automatic string policy_name(uvm_object obj);
`ifdef ACTIVE_POLICY_OFFICIAL
    return "-";
`else
    uvm_policy policy = obj.get_active_policy();
    return policy == null ? "null" : policy.get_type_name();
`endif
  endfunction

  function automatic void note(string hook, uvm_object obj, uvm_policy policy);
    seen.push_back($sformatf("%s:%s:%0d:%s", hook, obj.get_name(),
                             policy.get_active_object() == obj, policy_name(obj)));
  endfunction

  class leaf extends uvm_object;
    `uvm_object_utils(leaf)
    int unsigned value;
    function new(string name = "leaf");
      super.new(name);
    endfunction
    virtual function void do_print(uvm_printer printer);
      note("print", this, printer);
      printer.print_field_int("value", uvm_integral_t'(value), 32);
    endfunction
    virtual function bit do_compare(uvm_object rhs, uvm_comparer comparer);
      note("compare", this, comparer);
      return 1;
    endfunction
    virtual function void do_pack(uvm_packer packer);
      note("pack", this, packer);
      packer.pack_field_int(uvm_integral_t'(value), 32);
    endfunction
    virtual function void do_unpack(uvm_packer packer);
      note("unpack", this, packer);
      value = 32'(packer.unpack_field_int(32));
    endfunction
  endclass

  class node extends leaf;
    `uvm_object_utils(node)
    leaf child;
    node twin;
    function new(string name = "node");
      super.new(name);
      child = new("child");
    endfunction
    virtual function void do_print(uvm_printer printer);
      super.do_print(printer);
      printer.print_object("child", child);
      // A comparison inside the print: the comparer is on top of this object's
      // stack while it runs, and the printer is back on top afterwards.
      if (twin != null) begin
        void'(compare(twin));
        note("print_again", this, printer);
      end
    endfunction
  endclass

  function automatic string drain();
    string s = $sformatf("%0d", seen.size());
    foreach (seen[i]) s = {s, " ", seen[i]};
    seen.delete();
    return s;
  endfunction

  initial begin
    automatic node n = new("n");
    automatic node m = new("m");
    automatic bit bits[];
    n.twin = m;
    void'(n.sprint());
    $display("UT: print %s after %s %s", drain(), policy_name(n), policy_name(n.child));
    void'(n.compare(m));
    $display("UT: compare %s after %s", drain(), policy_name(n));
    void'(n.pack(bits));
    void'(m.unpack(bits));
    $display("UT: pack %s after %s %s", drain(), policy_name(n), policy_name(m));
`ifndef ACTIVE_POLICY_OFFICIAL
    begin
      automatic uvm_table_printer printer = new("printer");
      automatic uvm_comparer comparer = new("comparer");
      automatic int errors = uvm_report_server::get_server().get_severity_count(UVM_ERROR);
      n.push_active_policy(printer);
      n.push_active_policy(comparer);
      $display("UT: direct top %s", policy_name(n));
      n.push_active_policy(null);
      $display("UT: direct null errors %0d top %s",
               uvm_report_server::get_server().get_severity_count(UVM_ERROR) - errors,
               policy_name(n));
      $display("UT: direct pop %s then %s then %s", n.pop_active_policy().get_type_name(),
               n.pop_active_policy().get_type_name(), n.pop_active_policy() == null ? "null" : "?");
    end
`endif
  end
endmodule
