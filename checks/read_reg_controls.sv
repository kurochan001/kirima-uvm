// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for MEM-MAP-ACCESS, REGION-END, PREDICTOR-STATUS, TEST-SEQ-SKIPS
// and HDL-ANCESTORS. Each line starting with "UT:" is one observation.

`include "uvm_macros.svh"

module read_reg_controls;
  import uvm_pkg::*;

  int errors;
  class counter extends uvm_report_catcher;
    function new(string name = "counter"); super.new(name); endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_ERROR) begin errors++; return CAUGHT; end
      return THROW;
    endfunction
  endclass

  class word_mem extends uvm_mem;
    function new(string name, longint unsigned size, string access);
      super.new(name, size, 16, access, UVM_NO_COVERAGE);
    endfunction
  endclass

  // Backdoor storage with one word for each address.
  class store extends uvm_reg_backdoor;
    uvm_reg_data_t words[int];
    function new(string name = "store"); super.new(name); endfunction
    virtual task write(uvm_reg_item rw);
      for (int i = 0; i < rw.get_value_size(); i++)
        words[rw.get_offset() + i] = rw.get_value(i);
      rw.set_status(UVM_IS_OK);
    endtask
    virtual task read(uvm_reg_item rw); read_func(rw); endtask
    virtual function void read_func(uvm_reg_item rw);
      int a = rw.get_offset();
      rw.set_value(words.exists(a) ? words[a] : 0, 0);
      rw.set_status(UVM_IS_OK);
    endfunction
  endclass

  // Frontdoor on the same storage that counts the accesses.
  class front extends uvm_reg_frontdoor;
    store data;
    int reads, writes;
    function new(string name = "front"); super.new(name); endfunction
    virtual task body();
      uvm_reg_item rw = rw_info;
      if (rw.get_kind() == UVM_READ) begin
        reads++;
        rw.set_value(data.words.exists(rw.get_offset()) ? data.words[rw.get_offset()] : 0, 0);
      end
      else begin
        writes++;
        data.words[rw.get_offset()] = rw.get_value(0);
      end
      rw.set_status(UVM_IS_OK);
    endtask
  endclass

  class block extends uvm_reg_block;
    function new(string name); super.new(name, UVM_NO_COVERAGE); endfunction
  endclass

  task automatic accesses();
    string rights[3] = '{"RW", "RO", "WO"};
    string modes[2] = '{"RW", "RO"};
    uvm_status_e status, write_s;
    uvm_reg_data_t value;
    foreach (modes[m]) foreach (rights[r]) begin
      block b = new($sformatf("b_%s_%s", modes[m], rights[r]));
      uvm_reg_map one = b.create_map("one", 0, 2, UVM_LITTLE_ENDIAN, 0), both;
      word_mem single = new("single", 4, modes[m]), shared = new("shared", 4, modes[m]);
      store d = new("d");
      both = b.create_map("both", 0, 2, UVM_LITTLE_ENDIAN, 0);
      single.configure(b); shared.configure(b);
      one.add_mem(single, 0, rights[r]);
      one.add_mem(shared, 16, rights[r]);
      both.add_mem(shared, 0, "RW");
      b.lock_model();
      single.set_backdoor(d);
      errors = 0;
      $write("UT: %s memory, %s map: one map %s and %s, rights %s", modes[m], rights[r],
             single.get_access(), single.get_access(one), single.get_rights(one));
      $display("; two maps %s and %s, errors %0d", shared.get_access(one),
               shared.get_access(both), errors);
      errors = 0;
      single.write(write_s, 1, 'h55, UVM_BACKDOOR);
      single.read(status, 1, value, UVM_BACKDOOR);
      $write("UT: %s memory, %s map: backdoor write %s", modes[m], rights[r], write_s.name());
      $write(", stored %0h, read %s", d.words.exists(1) ? d.words[1] : 0, status.name());
      single.poke(status, 1, 'h66);
      single.peek(status, 1, value);
      $display(", poke and peek %0h %s, errors %0d", value, status.name(), errors);
    end
  endtask

  task automatic regions();
    block b = new("regions");
    word_mem m = new("m", 32, "RW");
    store d = new("d");
    uvm_mem_region r, after;
    uvm_status_e write_s, read_s, poke_s, peek_s, burst_s;
    uvm_reg_data_t v, two[] = new[2];
    b.default_map = b.create_map("map", 0, 2, UVM_LITTLE_ENDIAN, 0);
    m.configure(b);
    b.default_map.add_mem(m, 0);
    b.lock_model();
    m.set_backdoor(d);
    r = m.mam.reserve_region(8, 8);
    after = m.mam.reserve_region(12, 8);
    for (int k = 8; k < 20; k++) d.words[k] = 'h100 + k;
    for (int k = 0; k < 6; k++) begin
      errors = 0;
      r.write(write_s, k, 'ha0 + k, UVM_BACKDOOR);
      r.read(read_s, k, v, UVM_BACKDOOR);
      r.poke(poke_s, k, 'hb0 + k);
      r.peek(peek_s, k, v);
      $display("UT: region of %0d, offset %0d: %s %s %s %s, errors %0d, next region %0h",
               r.get_len(), k, write_s.name(), read_s.name(), poke_s.name(), peek_s.name(),
               errors, d.words[after.get_start_offset()]);
    end
    errors = 0;
    two[0] = 'hc0; two[1] = 'hc1;
    r.burst_write(burst_s, 2, two, UVM_BACKDOOR);
    $write("UT: region burst write of 2 at 2 %s", burst_s.name());
    r.burst_write(burst_s, 3, two, UVM_BACKDOOR);
    $display(", at 3 %s, errors %0d, next region %0h", burst_s.name(), errors,
             d.words[after.get_start_offset()]);
  endtask

  class beat extends uvm_sequence_item;
    `uvm_object_utils(beat)
    uvm_reg_bus_op op;
    function new(string name = "beat"); super.new(name); endfunction
  endclass

  class beat_adapter extends uvm_reg_adapter;
    function new(string name = "beat_adapter"); super.new(name); endfunction
    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
      return null;
    endfunction
    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
      beat b;
      void'($cast(b, bus_item));
      rw = b.op;
    endfunction
  endclass

  class plain_reg extends uvm_reg;
    uvm_reg_field f[$];
    int unsigned size;
    function new(string name, int unsigned n_bits = 16);
      super.new(name, n_bits, UVM_NO_COVERAGE);
      size = n_bits;
    endfunction
    function uvm_reg_field add(string name, int unsigned bits, int unsigned lsb, string access,
                               bit has_reset = 1);
      uvm_reg_field one = new(name);
      one.configure(this, bits, lsb, access, 0, 'h5a, has_reset, 0, 1);
      f.push_back(one);
      return one;
    endfunction
  endclass

  uvm_status_e published[$];
  class listener extends uvm_component;
    uvm_analysis_imp#(uvm_reg_item, listener) port;
    function new(string name, uvm_component parent);
      super.new(name, parent);
      port = new("port", this);
    endfunction
    virtual function void write(uvm_reg_item t); published.push_back(t.get_status()); endfunction
  endclass

  function automatic void predictions(uvm_reg_predictor#(beat) p);
    uvm_status_e s[3] = '{UVM_IS_OK, UVM_NOT_OK, UVM_HAS_X};
    uvm_reg_block b = p.map.get_parent();
    uvm_reg r = b.get_reg_by_name("wide");
    foreach (s[i]) foreach (s[j]) foreach (s[k]) if (i == 0 || j == 0 || k == 0) begin
      uvm_status_e now[3];
      now[0] = s[i]; now[1] = s[j]; now[2] = s[k];
      void'(r.predict('h111111));
      published.delete();
      foreach (now[w]) begin
        beat one = new("one");
        one.op.kind = UVM_WRITE; one.op.addr = w; one.op.data = 'ha0 + w; one.op.n_bits = 8;
        one.op.byte_en = '1; one.op.status = now[w];
        p.write(one);
      end
      $write("UT: words %s %s %s: mirror %0h, published", now[0].name(), now[1].name(),
             now[2].name(), r.get_mirrored_value());
      foreach (published[n]) $write(" %s", published[n].name());
      $display("");
    end
  endfunction

  task automatic skipped();
    block b = new("skips");
    plain_reg r[7];
    front fr[7], mf;
    word_mem m = new("m", 2, "RW");
    store md = new("md");
    uvm_reg_field f;
    uvm_reg_hw_reset_seq reset = new("reset");
    uvm_reg_single_bit_bash_seq bash;
    uvm_mem_single_access_seq single;
    string names[7] = '{"compared", "no_compare", "no_reset", "field_excluded", "excluded",
                        "user_policy", "mixed"};
    string resources[4] = '{"NO_MEM_ACCESS_TEST", "NO_MEM_SHARED_ACCESS_TEST", "NO_MEM_TESTS",
                            "NO_REG_SHARED_ACCESS_TEST"};
    b.default_map = b.create_map("map", 0, 2, UVM_LITTLE_ENDIAN, 0);
    void'(uvm_reg_field::define_access("USER"));
    foreach (r[i]) begin
      r[i] = new(names[i]);
      r[i].configure(b);
      if (i == 6) begin
        f = r[i].add("low", 8, 0, "RW");
        f.set_compare(UVM_NO_CHECK);
        f = r[i].add("high", 8, 8, "USER");
      end
      else f = r[i].add("f", 16, 0, i == 5 ? "USER" : "RW", i != 2);
      if (i == 1) f.set_compare(UVM_NO_CHECK);
      b.default_map.add_reg(r[i], i);
    end
    m.configure(b);
    b.default_map.add_mem(m, 16);
    b.lock_model();
    foreach (r[i]) begin
      fr[i] = new($sformatf("fr%0d", i));
      fr[i].data = new("data");
      fr[i].data.words[0] = i == 6 ? 'h5a5a : 'h5a;
      r[i].set_frontdoor(fr[i]);
    end
    uvm_resource_db#(bit)::set({"REG::", r[3].get_full_name(), ".f"}, "NO_REG_HW_RESET_TEST", 1);
    uvm_resource_db#(bit)::set({"REG::", r[4].get_full_name()}, "NO_REG_HW_RESET_TEST", 1);
    errors = 0;
    reset.model = b;
    reset.start(null);
    foreach (r[i]) $display("UT: reset sequence: %s read %0d times", names[i], fr[i].reads);
    $display("UT: reset sequence: errors %0d", errors);
    foreach (r[i]) if (i inside {0, 5, 6}) begin
      fr[i].writes = 0;
      errors = 0;
      bash = new("bash");
      bash.rg = r[i];
      bash.start(null);
      $display("UT: bit bash: %s written %0d times, errors %0d", names[i], fr[i].writes, errors);
    end
    mf = new("mf");
    mf.data = md;
    m.set_frontdoor(mf);
    m.set_backdoor(md);
    for (int k = -1; k < 4; k++) begin
      if (k >= 0) uvm_resource_db#(bit)::set({"REG::", m.get_full_name()}, resources[k], 1);
      errors = 0; mf.writes = 0; mf.reads = 0;
      single = new("single");
      single.mem = m;
      single.start(null);
      $display("UT: memory sequence with %s: writes %0d, reads %0d, errors %0d",
               k < 0 ? "no resource" : resources[k], mf.writes, mf.reads, errors);
      if (k >= 0) begin
        uvm_resource_base rsrc = uvm_resource_db#(bit)::get_by_name({"REG::", m.get_full_name()},
                                                                    resources[k], 0);
        rsrc.set_scope("nowhere");
      end
    end
  endtask

  function automatic string slices(uvm_hdl_path_concat paths[$]);
    slices = "";
    foreach (paths[i]) begin
      foreach (paths[i].slices[j]) slices = {slices, " ", paths[i].slices[j].path};
    end
    if (slices == "") slices = " none";
  endfunction

  function automatic void paths();
    block top = new("top"), mid = new("mid"), low = new("low");
    uvm_reg_file rf = new("rf");
    plain_reg r = new("r"), in_file = new("in_file");
    word_mem m = new("m", 4, "RW");
    uvm_hdl_path_concat p[$];
    string s[$], kinds[3] = '{"", "RTL", "GATES"};
    top.default_map = top.create_map("map", 0, 2, UVM_LITTLE_ENDIAN, 0);
    mid.default_map = mid.create_map("map", 0, 2, UVM_LITTLE_ENDIAN, 0);
    low.default_map = low.create_map("map", 0, 2, UVM_LITTLE_ENDIAN, 0);
    top.configure(null, "top_r"); mid.configure(top, "mid_r"); low.configure(mid, "low_r");
    top.default_map.add_submap(mid.default_map, 0);
    mid.default_map.add_submap(low.default_map, 0);
    rf.configure(low, null, "rf_r");
    void'(r.add("f", 16, 0, "RW")); void'(in_file.add("f", 16, 0, "RW"));
    r.configure(low); in_file.configure(low, rf); m.configure(low);
    low.default_map.add_reg(r, 0); low.default_map.add_reg(in_file, 1);
    low.default_map.add_mem(m, 8);
    top.add_hdl_path("top_g", "GATES"); mid.add_hdl_path("mid_g", "GATES");
    low.add_hdl_path("low_g", "GATES"); rf.add_hdl_path("rf_g", "GATES");
    r.add_hdl_path_slice("r_r", 0, 16, 1, "RTL"); r.add_hdl_path_slice("r_g", 0, 16, 1, "GATES");
    in_file.add_hdl_path_slice("i_r", 0, 16, 1, "RTL");
    in_file.add_hdl_path_slice("i_g", 0, 16, 1, "GATES");
    m.add_hdl_path_slice("m_r", 0, 16, 1, "RTL"); m.add_hdl_path_slice("m_g", 0, 16, 1, "GATES");
    top.lock_model();
    for (int k = 0; k < 4; k++) begin
      if (k == 1) mid.set_default_hdl_path("GATES");
      if (k == 2) low.set_default_hdl_path("RTL");
      if (k == 3) rf.set_default_hdl_path("GATES");
      foreach (kinds[i]) if (i == 0 || k == 3) begin
        $write("UT: defaults %s %s %s %s, kind '%s':", top.get_default_hdl_path(),
               mid.get_default_hdl_path(), low.get_default_hdl_path(), rf.get_default_hdl_path(),
               kinds[i]);
        r.get_full_hdl_path(p, kinds[i]); $write("%s", slices(p)); p.delete();
        in_file.get_full_hdl_path(p, kinds[i]); $write("%s", slices(p)); p.delete();
        m.get_full_hdl_path(p, kinds[i]); $write("%s", slices(p)); p.delete();
        low.get_full_hdl_path(s, kinds[i]); $write(" %s", s[0]);
        rf.get_full_hdl_path(s, kinds[i]); $display(" %s", s[0]);
      end
    end
  endfunction

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_reg_predictor#(beat) predictor;
    listener seen;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    virtual function void build_phase(uvm_phase phase);
      block b = new("wide_block");
      plain_reg r = new("wide", 24);
      beat_adapter a = new("a");
      counter c = new("c");
      uvm_report_cb::add(null, c);
      b.default_map = b.create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      r.configure(b);
      void'(r.add("f", 24, 0, "RW"));
      b.default_map.add_reg(r, 0);
      b.lock_model();
      predictor = new("predictor", this);
      predictor.map = b.default_map;
      predictor.adapter = a;
      seen = new("seen", this);
    endfunction
    virtual function void connect_phase(uvm_phase phase);
      predictor.reg_ap.connect(seen.port);
    endfunction
    virtual task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      accesses();
      regions();
      predictions(predictor);
      skipped();
      paths();
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
