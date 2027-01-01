// Copyright (c) 2027 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Issue #3, independent of UVM. Define TWO_INSIDE to reproduce the old form.
module randc_subset;
  class selector;
    randc bit [15:0] index;
    int entries[$];
`ifdef TWO_INSIDE
    constraint available { index inside {[0:entries.size()-1]}; }
`else
    constraint available { index <= entries.size()-1; }
`endif
  endclass

  class sparse extends selector;
    constraint subset { index inside {0, 2}; }
    function bit draw();
      return randomize(index);
    endfunction
  endclass

  initial begin
    automatic sparse s = new();
    bit [15:0] a, b;
    repeat (3) s.entries.push_back(0);
    repeat (2) begin
      if (!s.draw()) $fatal(1, "first draw failed");
      a = s.index;
      if (!s.draw()) $fatal(1, "second draw failed");
      b = s.index;
      if (!((a == 0 && b == 2) || (a == 2 && b == 0)))
        $fatal(1, "expected 0 and 2 once each, got %0d and %0d", a, b);
    end
    $display("UT: two complete cycles");
    $finish;
  end
endmodule
