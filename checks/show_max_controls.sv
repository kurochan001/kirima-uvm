// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0022 (SHOW-MAX). The controls compare two objects that
// differ in three fields with message limits 0, 1, 2 and 5, and print the
// number of miscompare messages of the fields and the summary of each
// comparison. Only the line for limit 0 should
// differ between the official release and the fix mode.

`include "uvm_macros.svh"

module show_max_controls;
  import uvm_pkg::*;

  class item extends uvm_object;
    int a, b, c;
    `uvm_object_utils_begin(item)
      `uvm_field_int(a, UVM_DEFAULT)
      `uvm_field_int(b, UVM_DEFAULT)
      `uvm_field_int(c, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass

  class catcher extends uvm_report_catcher;
    int fields;
    string summary;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      string m = get_message();
      if (get_id() != "MISCMP") return THROW;
      if (m.substr(0, 13) == "Miscompare for") fields++;
      else summary = m;
      return CAUGHT;
    endfunction
  endclass

  // The summary ends with the instance ids of the objects, which depend on
  // the number of objects created before; keep the text before the first one.
  function automatic string before_id(string s);
    foreach (s[i]) if (s[i] == "@") return s.substr(0, i - 1);
    return s;
  endfunction

  initial begin
    automatic item x = new("x"), y = new("y");
    automatic catcher c = new();
    automatic uvm_comparer cmp = new();
    automatic int unsigned limits[] = '{0, 1, 2, 5};

    uvm_report_cb::add(null, c);
    cmp.set_threshold(10);
    y.a = 1; y.b = 2; y.c = 3;
    foreach (limits[i]) begin
      bit same;
      c.fields = 0;
      c.summary = "";
      cmp.set_show_max(limits[i]);
      same = x.compare(y, cmp);
      $display("UT: limit %0d same %0d result %0d messages %0d summary %s", limits[i], same,
               cmp.get_result(), c.fields, before_id(c.summary));
    end
  end
endmodule
