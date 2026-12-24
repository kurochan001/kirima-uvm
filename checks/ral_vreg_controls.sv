// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for VREG-N-BYTES and VREG-REGION. Each line starting with "UT:"
// is one observation. A report catcher counts and catches the warnings and
// errors of each case, so the run goes on.

module ral_vreg_controls;
  import uvm_pkg::*;

  class counter extends uvm_report_catcher;
    int warnings, errors;
    function new(); super.new("counter"); endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_WARNING) begin warnings++; return CAUGHT; end
      if (get_severity() == UVM_ERROR) begin errors++; return CAUGHT; end
      return THROW;
    endfunction
    function string take();
      take = $sformatf("w%0d e%0d", warnings, errors);
      warnings = 0;
      errors = 0;
    endfunction
  endclass

  class blk_t extends uvm_reg_block;
    function new(string name); super.new(name, UVM_NO_COVERAGE); endfunction
  endclass

  // Places every allocation at offset 16, so the run does not depend on
  // the random choice of the default policy.
  class fixed_policy extends uvm_mem_mam_policy;
    constraint at_16 { start_offset == 16; }
  endclass

  counter c;

  function automatic int regions(uvm_mem_mam mam);
    uvm_mem_region r = mam.for_each(1);
    regions = 0;
    while (r != null) begin
      regions++;
      r = mam.for_each();
    end
  endfunction

  function automatic string where(uvm_vreg v);
    if (v.get_memory() == null) return "unimplemented";
    return $sformatf("%s size %0d offset %0d incr %0d", v.get_memory().get_name(), v.get_size(),
                     v.get_offset_in_memory(0), v.get_incr());
  endfunction

  // VREG-N-BYTES: widths before and after the implementation.
  function automatic void widths();
    blk_t top = new("widths");
    uvm_mem m16 = new("m16", 32, 16, "RW", UVM_NO_COVERAGE);
    uvm_mem m32 = new("m32", 32, 32, "RW", UVM_NO_COVERAGE);
    uvm_vreg v24 = new("v24", 24);
    uvm_vreg v32 = new("v32", 32);
    uvm_vreg v8 = new("v8", 8);
    top.configure();
    m16.configure(top); m32.configure(top);
    v24.configure(top);
    v32.configure(top, m16, 2, 0);
    v8.configure(top, m32, 2, 16);
    $display("UT: widths unimplemented v24 %0d", v24.get_n_bytes());
    void'(v24.implement(2, m16, 4));
    $display("UT: widths v24 in m16 bytes %0d memlocs %0d incr %0d", v24.get_n_bytes(),
             v24.get_n_memlocs(), v24.get_incr());
    $display("UT: widths v32 in m16 bytes %0d memlocs %0d incr %0d", v32.get_n_bytes(),
             v32.get_n_memlocs(), v32.get_incr());
    $display("UT: widths v8 in m32 bytes %0d memlocs %0d incr %0d, reports %s",
             v8.get_n_bytes(), v8.get_n_memlocs(), v8.get_incr(), c.take());
  endfunction

  // VREG-REGION: owners, releases and resizing.
  function automatic void regions_case();
    blk_t top = new("regions");
    uvm_mem m = new("m", 32, 8, "RW", UVM_NO_COVERAGE);
    uvm_mem n = new("n", 32, 8, "RW", UVM_NO_COVERAGE);
    uvm_vreg a = new("a", 16);
    uvm_vreg b = new("b", 16);
    uvm_vreg s = new("s", 8);
    uvm_mem_region r, other, plain;
    fixed_policy policy = new();
    top.configure();
    m.configure(top); n.configure(top);
    a.configure(top); b.configure(top);
    s.configure(top, n, 2, 20);
    void'(a.implement(2, m, 0, 2));
    r = a.get_region();
    $display("UT: regions implement owner %0d memory %0d count %0d, reports %s",
             r.get_virtual_registers() == a, r.get_memory() == m, regions(m.mam), c.take());
    other = b.allocate(2, m.mam, policy);
    $display("UT: regions allocate owner %0d static owner %0d count %0d, reports %s",
             other != null && other.get_virtual_registers() == b,
             s.get_region() != null && s.get_region().get_virtual_registers() == s,
             regions(m.mam), c.take());
    m.mam.release_region(r);
    $display("UT: regions manager release count %0d a %s, reports %s", regions(m.mam), where(a),
             c.take());
    plain = m.mam.reserve_region(24, 2);
    m.mam.release_region(plain);
    $display("UT: regions plain region released count %0d, reports %s", regions(m.mam),
             c.take());
    $display("UT: regions resize grow %0d a %s count %0d, reports %s", a.implement(3),
             where(a), regions(m.mam), c.take());
    $display("UT: regions resize shrink %0d a %s count %0d owner %0d, reports %s",
             a.implement(1), where(a), regions(m.mam),
             a.get_region() != null && a.get_region().get_virtual_registers() == a, c.take());
    plain = m.mam.reserve_region(4, 2);
    $display("UT: regions resize blocked %0d a %s count %0d owner %0d, reports %s",
             a.implement(4), where(a), regions(m.mam),
             a.get_region() != null && a.get_region().get_virtual_registers() == a, c.take());
    m.mam.release_region(plain);
    $display("UT: regions move to n %0d a %s m count %0d n count %0d, reports %s",
             a.implement(2, n, 0, 2), where(a), regions(m.mam), regions(n.mam), c.take());
    a.release_region();
    $display("UT: regions vreg release a %s n count %0d, reports %s", where(a), regions(n.mam),
             c.take());
    $display("UT: regions unimplemented resize %0d a %s, reports %s", a.implement(2), where(a),
             c.take());
  endfunction

  initial begin
    c = new();
    uvm_report_cb::add(null, c);
    widths();
    regions_case();
    $finish;
  end
endmodule
