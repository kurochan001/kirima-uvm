// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for MAM-POLICY. Each line starting with "UT:" is one observation:
// how many of 40 requests, each in a manager of its own, got a region with
// the property that the line names. The lines starting with "DETAIL:" print
// the random places of requests without released memory.

module ral_mam_controls;
  import uvm_pkg::*;

  localparam int TRIALS = 40;

  class errors_t extends uvm_report_catcher;
    int errors;
    function new(); super.new("errors"); endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_ERROR) begin errors++; return CAUGHT; end
      return THROW;
    endfunction
  endclass

  // Takes only start offsets that are multiples of 8, from first on.
  class aligned extends uvm_mem_mam_policy;
    uvm_reg_addr_t first;
    constraint on_eight { start_offset[2:0] == 0; start_offset >= first; }
  endclass

  function automatic uvm_mem_mam make(uvm_mem_mam::alloc_mode_e mode,
                                      uvm_mem_mam::locality_e locality,
                                      uvm_reg_addr_t last = 63);
    uvm_mem_mam_cfg cfg = new;
    cfg.n_bytes = 1;
    cfg.start_offset = 0;
    cfg.end_offset = last;
    cfg.mode = mode;
    cfg.locality = locality;
    make = new("mam", cfg);
  endfunction

  function automatic bit inside_of(uvm_mem_region r, uvm_reg_addr_t from, uvm_reg_addr_t to);
    return r != null && r.get_start_offset() >= from && r.get_end_offset() <= to;
  endfunction
  function automatic bit apart(uvm_mem_region r, uvm_reg_addr_t from, uvm_reg_addr_t to);
    return r != null && (r.get_end_offset() < from || r.get_start_offset() > to);
  endfunction
  function automatic bit beside(uvm_mem_region r, uvm_reg_addr_t from, uvm_reg_addr_t to);
    return r != null && (r.get_end_offset() + 1 == from || r.get_start_offset() == to + 1);
  endfunction
  // Reserve a region and release it again.
  function automatic void used(uvm_mem_mam mam, uvm_reg_addr_t from, uvm_reg_addr_t to);
    mam.release_region(mam.reserve_region(from, to - from + 1));
  endfunction
  function automatic void show(string label, int count);
    $display("UT: %s: %0d of %0d", label, count, TRIALS);
  endfunction

  function automatic void modes();
    int fresh = 0, full = 0, reuse = 0, most = 0, joined = 0, again = 0, all = 0;
    repeat (TRIALS) begin
      uvm_mem_mam mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::BROAD);
      used(mam, 0, 47);
      if (inside_of(mam.request_region(8), 48, 63)) fresh++;
      mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::BROAD);
      used(mam, 0, 63);
      if (mam.request_region(8) != null) full++;
      mam = make(uvm_mem_mam::THRIFTY, uvm_mem_mam::BROAD);
      used(mam, 40, 55);
      if (inside_of(mam.request_region(8), 40, 55)) reuse++;
      // Released memory that is smaller than the request. The smaller range
      // was released three times.
      mam = make(uvm_mem_mam::THRIFTY, uvm_mem_mam::BROAD);
      repeat (3) used(mam, 10, 11);
      used(mam, 30, 33);
      begin
        uvm_mem_region r = mam.request_region(8);
        if (r != null && r.get_start_offset() <= 30 && r.get_end_offset() >= 33) most++;
      end
      // Two released neighbors count as one range.
      mam = make(uvm_mem_mam::THRIFTY, uvm_mem_mam::BROAD);
      used(mam, 20, 23);
      used(mam, 24, 27);
      used(mam, 50, 55);
      if (inside_of(mam.request_region(8), 20, 27)) joined++;
      // Memory that was released, reserved and released again.
      mam = make(uvm_mem_mam::THRIFTY, uvm_mem_mam::BROAD);
      used(mam, 16, 23);
      used(mam, 16, 23);
      if (inside_of(mam.request_region(8), 16, 23)) again++;
      mam = make(uvm_mem_mam::THRIFTY, uvm_mem_mam::BROAD);
      void'(mam.reserve_region(32, 8));
      mam.release_all_regions();
      if (inside_of(mam.request_region(8), 32, 39)) all++;
    end
    show("greedy in the unused end of the space", fresh);
    show("greedy without unused memory gets a region", full);
    show("thrifty in released memory", reuse);
    show("thrifty over the larger of two small ranges", most);
    show("thrifty in two released neighbors", joined);
    show("thrifty in memory released twice", again);
    show("thrifty after release_all_regions", all);
  endfunction

  function automatic void localities();
    int near = 0, alone = 0, both = 0, mode_first = 0, blocked = 0, edge_of = 0;
    repeat (TRIALS) begin
      uvm_mem_mam mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::NEARBY);
      if (mam.request_region(8) != null) alone++;
      mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::NEARBY);
      void'(mam.reserve_region(24, 8));
      if (beside(mam.request_region(8), 24, 31)) near++;
      // One side was released before, so GREEDY leaves the other side.
      mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::NEARBY);
      void'(mam.reserve_region(24, 8));
      used(mam, 16, 23);
      if (inside_of(mam.request_region(8), 32, 39)) both++;
      // Both sides were released before.
      mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::NEARBY);
      void'(mam.reserve_region(24, 8));
      used(mam, 16, 23);
      used(mam, 32, 39);
      begin
        uvm_mem_region r = mam.request_region(8);
        if (apart(r, 16, 39)) mode_first++;
      end
      // No place of this size touches the region.
      mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::NEARBY);
      void'(mam.reserve_region(4, 4));
      void'(mam.reserve_region(12, 4));
      if (inside_of(mam.request_region(8), 16, 23)) blocked++;
      mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::NEARBY);
      void'(mam.reserve_region(56, 8));
      if (inside_of(mam.request_region(8), 48, 55)) edge_of++;
    end
    show("nearby without a region gets a region", alone);
    show("nearby beside a region", near);
    show("nearby and greedy on the unused side", both);
    show("nearby and greedy apart from two released sides", mode_first);
    show("nearby beside the outer end of two regions", blocked);
    show("nearby before the region at the end of the space", edge_of);
  endfunction

  function automatic void policies();
    int greedy = 0, thrifty = 0, kept = 0, changed = 0, failed = 0;
    errors_t probe = new();
    repeat (TRIALS) begin
      uvm_mem_mam mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::BROAD);
      aligned policy = new;
      uvm_mem_region r;
      used(mam, 0, 40);
      r = mam.request_region(8, policy);
      if (inside_of(r, 41, 63) && r.get_start_offset() % 8 == 0) greedy++;
      mam = make(uvm_mem_mam::THRIFTY, uvm_mem_mam::BROAD);
      used(mam, 14, 25);
      r = mam.request_region(8, policy);
      if (r != null && r.get_start_offset() == 16) thrifty++;
      // The policy excludes every place that suits the mode.
      mam = make(uvm_mem_mam::THRIFTY, uvm_mem_mam::BROAD);
      used(mam, 0, 15);
      policy.first = 32;
      r = mam.request_region(8, policy);
      if (inside_of(r, 32, 63) && r.get_start_offset() % 8 == 0) kept++;
      // A new configuration changes the mode of the same manager.
      mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::BROAD);
      used(mam, 8, 23);
      begin
        uvm_mem_mam_cfg cfg = new;
        cfg.n_bytes = 1;
        cfg.start_offset = 0;
        cfg.end_offset = 127;
        cfg.mode = uvm_mem_mam::THRIFTY;
        cfg.locality = uvm_mem_mam::BROAD;
        void'(mam.reconfigure(cfg));
      end
      if (inside_of(mam.request_region(16), 8, 23)) changed++;
      mam = make(uvm_mem_mam::THRIFTY, uvm_mem_mam::NEARBY, 15);
      used(mam, 0, 3);
      void'(mam.reserve_region(4, 8));
      uvm_report_cb::add(null, probe);
      if (mam.request_region(8) == null) failed++;
      uvm_report_cb::delete(null, probe);
    end
    show("greedy with an aligned policy", greedy);
    show("thrifty with an aligned policy", thrifty);
    show("a policy that excludes released memory keeps its constraints", kept);
    show("thrifty after reconfigure", changed);
    show("a request that does not fit returns null", failed);
    $display("UT: errors for requests that do not fit: %0d", probe.errors);
  endfunction

  function automatic void plain();
    uvm_mem_mam mam = make(uvm_mem_mam::GREEDY, uvm_mem_mam::BROAD, 1023);
    string places = "";
    repeat (12) begin
      uvm_mem_region r = mam.request_region(8);
      places = {places, $sformatf(" %0h", r.get_start_offset())};
    end
    $display("DETAIL: places without released memory%s", places);
  endfunction

  initial begin
    plain();
    modes();
    localities();
    policies();
  end
endmodule
