// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for MEM-LOCATION-OFFSET, REG-FIELD-BY-NAME, COVERAGE-PREVIOUS,
// RIGHTS-UNMAPPED, BLOCK-MAP-BY-NAME and HDL-DEFAULT-INHERIT. Each line
// starting with "UT:" is one observation. A report catcher counts and
// catches the warnings and errors of each case, so the run goes on.

module ral_query_controls;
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
    function new(string name); super.new(name, UVM_CVR_ADDR_MAP); endfunction
  endclass
  class reg_t extends uvm_reg;
    function new(string name, int unsigned width = 16);
      super.new(name, width, UVM_CVR_REG_BITS | UVM_CVR_FIELD_VALS);
    endfunction
  endclass

  counter c;

  // MEM-LOCATION-OFFSET: offsets of locations 0, 1 and 3 in maps of several
  // address units, and in a submap.
  function automatic void offsets();
    blk_t top = new("offsets");
    blk_t sub = new("sub");
    uvm_mem m8 = new("m8", 4, 8, "RW", UVM_NO_COVERAGE);
    uvm_mem m32 = new("m32", 4, 32, "RW", UVM_NO_COVERAGE);
    uvm_mem w32 = new("w32", 4, 32, "RW", UVM_NO_COVERAGE);
    uvm_mem w8 = new("w8", 4, 8, "RW", UVM_NO_COVERAGE);
    uvm_mem s16 = new("s16", 4, 16, "RW", UVM_NO_COVERAGE);
    uvm_reg_map bytes, words, root, child;
    top.configure();
    sub.configure(top);
    m8.configure(top); m32.configure(top); w32.configure(top); w8.configure(top);
    s16.configure(sub);
    bytes = top.create_map("bytes", 'h1000, 4, UVM_LITTLE_ENDIAN, 1);
    words = top.create_map("words", 'h2000, 4, UVM_LITTLE_ENDIAN, 0);
    root = top.create_map("root", 'h4000, 2, UVM_LITTLE_ENDIAN, 1);
    child = sub.create_map("child", 0, 2, UVM_LITTLE_ENDIAN, 1);
    bytes.add_mem(m8, 'h10);
    bytes.add_mem(m32, 'h40);
    words.add_mem(w32, 'h10);
    words.add_mem(w8, 'h40);
    child.add_mem(s16, 'h8);
    root.add_submap(child, 'h100);
    top.lock_model();
    $display("UT: offset m8 byte map %0h %0h %0h", m8.get_offset(0, bytes),
             m8.get_offset(1, bytes), m8.get_offset(3, bytes));
    $display("UT: offset m32 byte map %0h %0h %0h address %0h %0h", m32.get_offset(0, bytes),
             m32.get_offset(1, bytes), m32.get_offset(3, bytes),
             m32.get_address(1, bytes), m32.get_address(3, bytes));
    $display("UT: offset w32 word map %0h %0h %0h address %0h %0h", w32.get_offset(0, words),
             w32.get_offset(1, words), w32.get_offset(3, words),
             w32.get_address(1, words), w32.get_address(3, words));
    $display("UT: offset w8 word map %0h %0h %0h address %0h %0h", w8.get_offset(0, words),
             w8.get_offset(1, words), w8.get_offset(3, words),
             w8.get_address(1, words), w8.get_address(3, words));
    $display("UT: offset s16 through the root map %0h %0h %0h address %0h, own map %0h",
             s16.get_offset(0, root), s16.get_offset(1, root), s16.get_offset(3, root),
             s16.get_address(1, root), s16.get_offset(3, child));
    $display("UT: offset default argument %0h, reports %s", m32.get_offset(),
             c.take());
  endfunction

  // REG-FIELD-BY-NAME: fields found before and after the lock, a name used
  // in two registers, a name that only differs in case, and a missing name.
  function automatic void field_names();
    blk_t top = new("names");
    reg_t a = new("a");
    reg_t b = new("b");
    uvm_reg_field a_lo = new("lo");
    uvm_reg_field a_hi = new("hi");
    uvm_reg_field b_lo = new("lo");
    uvm_reg_field b_case = new("Lo");
    uvm_reg_map map;
    top.configure();
    a.configure(top); b.configure(top);
    a_lo.configure(a, 8, 0, "RW", 0, 0, 1, 0, 1);
    a_hi.configure(a, 8, 8, "RW", 0, 0, 1, 0, 1);
    b_lo.configure(b, 4, 0, "RW", 0, 0, 1, 0, 1);
    b_case.configure(b, 4, 4, "RW", 0, 0, 1, 0, 1);
    $display("UT: field before lock a.lo %0d a.hi %0d b.lo %0d b.Lo %0d, reports %s",
             a.get_field_by_name("lo") == a_lo, a.get_field_by_name("hi") == a_hi,
             b.get_field_by_name("lo") == b_lo, b.get_field_by_name("Lo") == b_case, c.take());
    $display("UT: field before lock missing %0d, reports %s",
             a.get_field_by_name("LO") == null, c.take());
    map = top.create_map("map", 0, 2, UVM_LITTLE_ENDIAN);
    map.add_reg(a, 0);
    map.add_reg(b, 2);
    top.lock_model();
    $display("UT: field after lock a.lo %0d b.lo %0d b.Lo %0d missing %0d, reports %s",
             a.get_field_by_name("lo") == a_lo, b.get_field_by_name("lo") == b_lo,
             b.get_field_by_name("Lo") == b_case, b.get_field_by_name("hi") == null, c.take());
  endfunction

  // COVERAGE-PREVIOUS: the values returned by a sequence of calls.
  function automatic void coverage();
    blk_t top = new("coverage");
    blk_t sub = new("sub");
    reg_t r = new("r");
    uvm_mem m = new("m", 4, 8, "RW", UVM_CVR_ADDR_MAP);
    uvm_reg_cvr_t got[4];
    top.configure();
    sub.configure(top);
    r.configure(sub);
    m.configure(sub);
    got[0] = r.set_coverage(UVM_CVR_REG_BITS);
    got[1] = r.set_coverage(UVM_CVR_ALL);
    got[2] = r.set_coverage(UVM_NO_COVERAGE);
    got[3] = r.set_coverage(UVM_NO_COVERAGE);
    $display("UT: coverage register returns %0h %0h %0h %0h", got[0], got[1], got[2], got[3]);
    got[0] = m.set_coverage(UVM_CVR_ALL);
    got[1] = m.set_coverage(UVM_CVR_FIELD_VALS);
    got[2] = m.set_coverage(UVM_CVR_ADDR_MAP);
    $display("UT: coverage memory returns %0h %0h %0h, now %0d", got[0], got[1], got[2],
             m.get_coverage(UVM_CVR_ADDR_MAP));
    void'(r.set_coverage(UVM_CVR_FIELD_VALS));
    got[0] = top.set_coverage(UVM_CVR_ALL);
    got[1] = top.set_coverage(UVM_CVR_REG_BITS);
    got[2] = sub.set_coverage(UVM_NO_COVERAGE);
    $display("UT: coverage blocks return %0h %0h %0h, register now %0d %0d", got[0], got[1],
             got[2], r.get_coverage(UVM_CVR_REG_BITS), r.get_coverage(UVM_CVR_FIELD_VALS));
  endfunction

  // RIGHTS-UNMAPPED: rights of a memory mapped once, of a shared memory, of
  // a memory in a submap, and of virtual registers in them.
  function automatic void rights();
    blk_t top = new("rights");
    blk_t sub = new("sub");
    uvm_mem one = new("one", 8, 8, "RW", UVM_NO_COVERAGE);
    uvm_mem two = new("two", 8, 8, "RW", UVM_NO_COVERAGE);
    uvm_mem deep = new("deep", 8, 8, "RW", UVM_NO_COVERAGE);
    uvm_vreg v_one = new("v_one", 8);
    uvm_vreg v_two = new("v_two", 8);
    uvm_reg_map a, b, other, root, child;
    string got[5];
    top.configure();
    sub.configure(top);
    one.configure(top); two.configure(top); deep.configure(sub);
    a = top.create_map("a", 0, 1, UVM_LITTLE_ENDIAN);
    b = top.create_map("b", 'h100, 1, UVM_LITTLE_ENDIAN);
    other = top.create_map("other", 'h200, 1, UVM_LITTLE_ENDIAN);
    root = top.create_map("root", 'h300, 1, UVM_LITTLE_ENDIAN);
    child = sub.create_map("child", 0, 1, UVM_LITTLE_ENDIAN);
    a.add_mem(one, 0);
    a.add_mem(two, 'h10, "RW");
    b.add_mem(two, 'h10, "RO");
    child.add_mem(deep, 0);
    root.add_submap(child, 'h40);
    v_one.configure(top, one, 2);
    v_two.configure(top, two, 2);
    top.set_default_map(a);
    top.lock_model();
    got[0] = one.get_rights(); got[1] = one.get_rights(a);
    $display("UT: rights one null %s own %s, reports %s", got[0], got[1], c.take());
    got[0] = one.get_rights(other);
    $display("UT: rights one unrelated %s, reports %s", got[0], c.take());
    got[0] = two.get_rights(a); got[1] = two.get_rights(b); got[2] = two.get_rights(other);
    $display("UT: rights two a %s b %s unrelated %s, reports %s", got[0], got[1], got[2],
             c.take());
    got[0] = deep.get_rights(root); got[1] = deep.get_rights(child);
    $display("UT: rights deep root %s child %s, reports %s", got[0], got[1], c.take());
    got[0] = v_one.get_rights(a); got[1] = v_two.get_rights(b);
    $display("UT: rights vregs own %s %s, reports %s", got[0], got[1], c.take());
    got[0] = v_one.get_rights(other);
    $display("UT: rights vreg one unrelated %s, reports %s", got[0], c.take());
    got[0] = v_two.get_rights(other);
    $display("UT: rights vreg two unrelated %s, reports %s", got[0], c.take());
  endfunction

  // BLOCK-MAP-BY-NAME: the order of the searches.
  function automatic void map_names();
    blk_t top = new("maps");
    blk_t first = new("first");
    blk_t second = new("second");
    blk_t deep = new("deep");
    uvm_reg_map t_map, f_map, f_twin, s_twin, d_only, sub_map, s_sub;
    top.configure();
    first.configure(top);
    second.configure(top);
    deep.configure(first);
    t_map = top.create_map("t_map", 0, 1, UVM_LITTLE_ENDIAN);
    f_map = first.create_map("f_map", 0, 1, UVM_LITTLE_ENDIAN);
    f_twin = first.create_map("twin", 0, 1, UVM_LITTLE_ENDIAN);
    s_twin = second.create_map("twin", 0, 1, UVM_LITTLE_ENDIAN);
    d_only = deep.create_map("d_only", 0, 1, UVM_LITTLE_ENDIAN);
    sub_map = second.create_map("sub", 0, 1, UVM_LITTLE_ENDIAN);
    s_sub = deep.create_map("sub", 0, 1, UVM_LITTLE_ENDIAN);
    t_map.add_submap(sub_map, 'h100);
    $display("UT: maps own %0d submap %0d, reports %s", top.get_map_by_name("t_map") == t_map,
             top.get_map_by_name("sub") == sub_map, c.take());
    $display("UT: maps child %0d grandchild %0d twin first %0d, reports %s",
             top.get_map_by_name("f_map") == f_map, top.get_map_by_name("d_only") == d_only,
             top.get_map_by_name("twin") == f_twin, c.take());
    $display("UT: maps from first: deep %0d, own twin %0d, missing %0d, reports %s",
             first.get_map_by_name("d_only") == d_only, first.get_map_by_name("twin") == f_twin,
             first.get_map_by_name("t_map") == null, c.take());
  endfunction

  // HDL-DEFAULT-INHERIT: defaults while the root and a child change theirs.
  function automatic string kinds(uvm_reg_block blocks[$], uvm_reg_file files[$]);
    kinds = "";
    foreach (blocks[i]) kinds = {kinds, " ", blocks[i].get_default_hdl_path()};
    foreach (files[i]) kinds = {kinds, " ", files[i].get_default_hdl_path()};
  endfunction
  function automatic void hdl_defaults();
    blk_t top = new("hdl");
    blk_t kid = new("kid");
    blk_t peer = new("peer");
    blk_t grand = new("grand");
    uvm_reg_file outer = new("outer");
    uvm_reg_file inner = new("inner");
    uvm_reg_file loose = new("loose");
    uvm_reg_block blocks[$];
    uvm_reg_file files[$];
    top.configure();
    kid.configure(top);
    peer.configure(top);
    grand.configure(kid);
    outer.configure(kid, null, "outer");
    inner.configure(kid, outer, "inner");
    blocks = '{top, kid, peer, grand};
    files = '{outer, inner};
    $display("UT: hdl start%s, loose %s", kinds(blocks, files), loose.get_default_hdl_path());
    top.set_default_hdl_path("GATE");
    $display("UT: hdl root GATE%s", kinds(blocks, files));
    kid.set_default_hdl_path("TLM");
    top.set_default_hdl_path("CPU");
    $display("UT: hdl kid TLM, root CPU%s", kinds(blocks, files));
    outer.set_default_hdl_path("NET");
    $display("UT: hdl outer NET%s", kinds(blocks, files));
    $display("UT: hdl reports %s", c.take());
  endfunction

  initial begin
    c = new();
    uvm_report_cb::add(null, c);
    offsets();
    field_names();
    coverage();
    rights();
    map_names();
    hdl_defaults();
    $finish;
  end
endmodule
