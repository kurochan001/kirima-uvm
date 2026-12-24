// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0044 (REAL-RADIX). An object has two real fields for
// each radix flag: none, UVM_REAL, UVM_REAL_DEC and UVM_REAL_EXP. A printer
// keeps the type, size and value of each element and counts its print_real
// calls. The controls print them for each field.
`include "uvm_macros.svh"
module real_radix_controls;
  import uvm_pkg::*;
  class keeping_printer extends uvm_printer;
    string seen[string];
    int real_calls;
    function new(string name = "keeping_printer");
      super.new(name);
    endfunction
    virtual function void print_real(string name, real value, byte scope_separator = ".");
      real_calls++;
      super.print_real(name, value, scope_separator);
    endfunction
    virtual function void push_element(string name, string type_name, string size,
                                       string value = "");
      super.push_element(name, type_name, size, value);
      seen[name] = {type_name, " ", size, " ", value};
    endfunction
    virtual function string emit();
      return "";
    endfunction
  endclass
  class item extends uvm_object;
    real plain_small = 1.25, plain_large = 125000000.0;
    real general_small = 1.25, general_large = 125000000.0;
    real decimal_small = 1.25, decimal_large = -3500000000.0;
    real exponential_small = 1.25, exponential_large = -2.5;
    `uvm_object_utils_begin(item)
      `uvm_field_real(plain_small, UVM_PRINT)
      `uvm_field_real(plain_large, UVM_PRINT)
      `uvm_field_real(general_small, UVM_PRINT | UVM_REAL)
      `uvm_field_real(general_large, UVM_PRINT | UVM_REAL)
      `uvm_field_real(decimal_small, UVM_PRINT | UVM_REAL_DEC)
      `uvm_field_real(decimal_large, UVM_PRINT | UVM_REAL_DEC)
      `uvm_field_real(exponential_small, UVM_PRINT | UVM_REAL_EXP)
      `uvm_field_real(exponential_large, UVM_PRINT | UVM_REAL_EXP)
    `uvm_object_utils_end
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass
  initial begin
    automatic item it = new();
    automatic keeping_printer p = new();
    automatic string names[$] = '{"plain_small", "plain_large", "general_small",
      "general_large", "decimal_small", "decimal_large", "exponential_small",
      "exponential_large"};
    void'(it.sprint(p));
    foreach (names[i]) $display("UT: %s %s", names[i], p.seen[names[i]]);
    $display("UT: print_real calls %0d", p.real_calls);
  end
endmodule
