// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// Small loads for C1. +LOAD=<name> selects one, +N=<count> repeats its
// operation and +M=<size> sets what the operation has to search or walk:
//
//   hier        build and phase N components, M in each group
//   item        send N items through a sequencer, M sequences compete
//   objection   raise and drop N times from a component M levels deep
//   config_get  get N times with M literal scopes under one name
//   config_glob the same with M wildcard scopes
//   config_set  set N new scopes after M others under one name
//   factory     create N objects with M type overrides of other types
//   report_off  N messages that the verbosity suppresses
//   report_on   N messages that are printed
//   analysis    write N times to a port with M subscribers
//   pack        pack and unpack N 32-bit values, M in each batch
//   pack_bits, pack_bytes, pack_ints, pack_field, pack_string
//               N times pack M bytes as such a value, copy the stream to
//               another packer and unpack them there
//   reg         write and read N times through a map with M registers
//   env         N random items through an agent with a scoreboard, M per
//               objection
//
// The design is the same for every load, so a difference in time between two
// values of N holds no compilation. Every load ends with one LOAD line, whose
// sum follows the results of the operations, so that a library that returns
// something else shows. Suppressed messages have no result to follow.

package uvm_load_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  int n = 1;
  int m = 1;
  int unsigned sum;

  function automatic void add(int unsigned value);
    sum = sum * 31 + value + 1;
  endfunction

  class load_item extends uvm_sequence_item;
    rand bit [31:0] addr;
    rand bit [31:0] data;
    rand bit        write;
    `uvm_object_utils_begin(load_item)
      `uvm_field_int(addr, UVM_ALL_ON)
      `uvm_field_int(data, UVM_ALL_ON)
      `uvm_field_int(write, UVM_ALL_ON)
    `uvm_object_utils_end
    function new(string name = "load_item");
      super.new(name);
    endfunction
  endclass

  typedef uvm_sequencer #(load_item) load_sequencer;

  // hier

  class load_leaf extends uvm_component;
    `uvm_component_utils(load_leaf)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void end_of_elaboration_phase(uvm_phase phase);
      add(get_depth());
    endfunction
  endclass

  class load_group extends uvm_component;
    int size;
    `uvm_component_utils(load_group)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      for (int i = 0; i < size; i++)
        void'(load_leaf::type_id::create($sformatf("leaf%0d", i), this));
    endfunction
  endclass

  // item: a driver that takes no time, so that only the handshake costs

  class load_driver extends uvm_driver #(load_item);
    `uvm_component_utils(load_driver)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
      forever begin
        seq_item_port.get_next_item(req);
        add(req.data);
        seq_item_port.item_done();
      end
    endtask
  endclass

  class load_sequence extends uvm_sequence #(load_item);
    int count;
    int unsigned base;
    `uvm_object_utils(load_sequence)
    function new(string name = "load_sequence");
      super.new(name);
    endfunction
    task body();
      for (int i = 0; i < count; i++) begin
        req = load_item::type_id::create("req");
        start_item(req);
        req.data = base + i;
        finish_item(req);
      end
    endtask
  endclass

  // objection: a chain of components, the last of which raises and drops

  class load_chain extends uvm_component;
    int level;
    load_chain next;
    `uvm_component_utils(load_chain)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      if (level > 1) begin
        next = load_chain::type_id::create("c", this);
        next.level = level - 1;
      end
    endfunction
    function load_chain last();
      return next == null ? this : next.last();
    endfunction
  endclass

  // analysis

  class load_subscriber extends uvm_subscriber #(load_item);
    `uvm_component_utils(load_subscriber)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void write(load_item t);
      add(t.data);
    endfunction
  endclass

  // reg

  class load_reg extends uvm_reg;
    uvm_reg_field value;
    `uvm_object_utils(load_reg)
    function new(string name = "load_reg");
      super.new(name, 32, UVM_NO_COVERAGE);
    endfunction
    virtual function void build();
      value = uvm_reg_field::type_id::create("value");
      value.configure(this, 32, 0, "RW", 0, 0, 1, 1, 1);
    endfunction
  endclass

  class load_block extends uvm_reg_block;
    load_reg regs[$];
    `uvm_object_utils(load_block)
    function new(string name = "load_block");
      super.new(name, UVM_NO_COVERAGE);
    endfunction
    virtual function void build();
      default_map = create_map("map", 0, 4, UVM_LITTLE_ENDIAN);
      for (int i = 0; i < m; i++) begin
        load_reg r = load_reg::type_id::create($sformatf("r%0d", i));
        r.configure(this);
        r.build();
        default_map.add_reg(r, 4 * i, "RW");
        regs.push_back(r);
      end
    endfunction
  endclass

  class load_adapter extends uvm_reg_adapter;
    `uvm_object_utils(load_adapter)
    function new(string name = "load_adapter");
      super.new(name);
    endfunction
    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
      load_item item = load_item::type_id::create("bus");
      item.addr = rw.addr;
      item.data = rw.data;
      item.write = rw.kind == UVM_WRITE;
      return item;
    endfunction
    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
      load_item item;
      if (!$cast(item, bus_item)) return;
      rw.kind = item.write ? UVM_WRITE : UVM_READ;
      rw.addr = item.addr;
      rw.data = item.data;
      rw.status = UVM_IS_OK;
    endfunction
  endclass

  class load_memory extends uvm_driver #(load_item);
    bit [31:0] store[bit [31:0]];
    `uvm_component_utils(load_memory)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
      forever begin
        seq_item_port.get_next_item(req);
        if (req.write) store[req.addr] = req.data;
        else req.data = store.exists(req.addr) ? store[req.addr] : 0;
        seq_item_port.item_done();
      end
    endtask
  endclass

  // env: what an ordinary testbench does for each transaction

  class load_bus extends uvm_object;
    load_item item;
    event driven;
    `uvm_object_utils(load_bus)
    function new(string name = "load_bus");
      super.new(name);
    endfunction
  endclass

  class load_env_driver extends uvm_driver #(load_item);
    load_bus bus;
    uvm_analysis_port #(load_item) sent;
    `uvm_component_utils(load_env_driver)
    function new(string name, uvm_component parent);
      super.new(name, parent);
      sent = new("sent", this);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db#(load_bus)::get(this, "", "bus", bus))
        `uvm_fatal("NOBUS", "no bus")
    endfunction
    task run_phase(uvm_phase phase);
      forever begin
        seq_item_port.get_next_item(req);
        `uvm_info("DRV", $sformatf("drive %s", req.sprint()), UVM_HIGH)
        sent.write(req);
        #10;
        bus.item = req;
        ->bus.driven;
        #1;
        seq_item_port.item_done();
      end
    endtask
  endclass

  class load_monitor extends uvm_monitor;
    load_bus bus;
    uvm_analysis_port #(load_item) seen;
    `uvm_component_utils(load_monitor)
    function new(string name, uvm_component parent);
      super.new(name, parent);
      seen = new("seen", this);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db#(load_bus)::get(this, "", "bus", bus))
        `uvm_fatal("NOBUS", "no bus")
    endfunction
    task run_phase(uvm_phase phase);
      load_item item;
      forever begin
        @(bus.driven);
        item = load_item::type_id::create("item");
        item.copy(bus.item);
        `uvm_info("MON", $sformatf("saw %s", item.sprint()), UVM_HIGH)
        seen.write(item);
      end
    endtask
  endclass

  class load_scoreboard extends uvm_scoreboard;
    uvm_tlm_analysis_fifo #(load_item) want;
    uvm_tlm_analysis_fifo #(load_item) got;
    `uvm_component_utils(load_scoreboard)
    function new(string name, uvm_component parent);
      super.new(name, parent);
      want = new("want", this);
      got = new("got", this);
    endfunction
    task run_phase(uvm_phase phase);
      load_item a, b;
      forever begin
        got.get(b);
        want.get(a);
        if (!a.compare(b)) `uvm_error("SCB", "mismatch")
        else `uvm_info("SCB", "match", UVM_HIGH)
        add(b.data);
      end
    endtask
  endclass

  class load_agent extends uvm_agent;
    load_sequencer sequencer;
    load_env_driver driver;
    load_monitor monitor;
    `uvm_component_utils(load_agent)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      sequencer = load_sequencer::type_id::create("sequencer", this);
      driver = load_env_driver::type_id::create("driver", this);
      monitor = load_monitor::type_id::create("monitor", this);
    endfunction
    function void connect_phase(uvm_phase phase);
      driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction
  endclass

  class load_env extends uvm_env;
    load_agent agent;
    load_scoreboard scoreboard;
    `uvm_component_utils(load_env)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      agent = load_agent::type_id::create("agent", this);
      scoreboard = load_scoreboard::type_id::create("scoreboard", this);
    endfunction
    function void connect_phase(uvm_phase phase);
      agent.driver.sent.connect(scoreboard.want.analysis_export);
      agent.monitor.seen.connect(scoreboard.got.analysis_export);
    endfunction
  endclass

  class load_env_sequence extends uvm_sequence #(load_item);
    int count;
    `uvm_object_utils(load_env_sequence)
    function new(string name = "load_env_sequence");
      super.new(name);
    endfunction
    task body();
      repeat (count) begin
        `uvm_create(req)
        start_item(req);
        if (!req.randomize()) `uvm_error("SEQ", "randomize failed")
        finish_item(req);
      end
    endtask
  endclass

  // The test builds what the load needs and runs it.

  class load_test extends uvm_test;
    string load;
    load_sequencer sequencer;
    load_chain chain;
    uvm_analysis_port #(load_item) port;
    load_subscriber subscribers[$];
    load_block block;
    load_env env;
    `uvm_component_utils(load_test)

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!$value$plusargs("LOAD=%s", load)) `uvm_fatal("LOAD", "+LOAD is missing")
      void'($value$plusargs("N=%d", n));
      void'($value$plusargs("M=%d", m));
      if (n < 0 || m < 1) `uvm_fatal("LOAD", "N must be at least 0 and M at least 1")
      case (load)
        "hier":
          for (int i = 0; i * m < n; i++) begin
            load_group g = load_group::type_id::create($sformatf("g%0d", i), this);
            g.size = (i + 1) * m <= n ? m : n - i * m;
          end
        "item": begin
          load_driver driver = load_driver::type_id::create("driver", this);
          sequencer = load_sequencer::type_id::create("sequencer", this);
          driver.seq_item_port.connect(sequencer.seq_item_export);
        end
        "objection": begin
          chain = load_chain::type_id::create("c", this);
          chain.level = m;
        end
        "analysis": begin
          port = new("port", this);
          for (int i = 0; i < m; i++) begin
            subscribers.push_back(load_subscriber::type_id::create($sformatf("s%0d", i), this));
            port.connect(subscribers[i].analysis_export);
          end
        end
        "reg": begin
          load_memory memory = load_memory::type_id::create("memory", this);
          sequencer = load_sequencer::type_id::create("sequencer", this);
          memory.seq_item_port.connect(sequencer.seq_item_export);
          block = load_block::type_id::create("block");
          block.build();
          block.lock_model();
        end
        "env": begin
          load_bus bus = load_bus::type_id::create("bus");
          uvm_config_db#(load_bus)::set(this, "env.agent.*", "bus", bus);
          env = load_env::type_id::create("env", this);
        end
        "config_get", "config_glob", "config_set", "factory", "report_off", "report_on", "pack",
          "pack_bits", "pack_bytes", "pack_ints", "pack_field", "pack_string": ;
        default: `uvm_fatal("LOAD", {"unknown load ", load})
      endcase
    endfunction

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      case (load)
        "item": run_items();
        "objection": run_objections(phase);
        "config_get": run_gets("");
        "config_glob": run_gets("*");
        "config_set": run_sets();
        "factory": run_creates();
        "report_off": for (int i = 0; i < n; i++) `uvm_info("LOAD", $sformatf("message %0d", i), UVM_HIGH)
        "report_on": for (int i = 0; i < n; i++) `uvm_info("LOAD", $sformatf("message %0d", i), UVM_LOW)
        "analysis": run_writes();
        "pack": run_packs();
        "pack_bits", "pack_bytes", "pack_ints", "pack_field", "pack_string": run_streams();
        "reg": run_registers();
        "env": run_env(phase);
        default: ;
      endcase
      phase.drop_objection(this);
    endtask

    task run_items();
      for (int k = 0; k < m; k++) begin
        automatic load_sequence s = load_sequence::type_id::create($sformatf("seq%0d", k));
        s.count = n / m + (k < n % m ? 1 : 0);
        s.base = k << 24;
        fork
          s.start(sequencer);
        join_none
      end
      wait fork;
    endtask

    task run_objections(uvm_phase phase);
      load_chain last = chain.last();
      for (int i = 0; i < n; i++) begin
        phase.raise_objection(last);
        #1;
        add(phase.get_objection_count(last) + i);
        phase.drop_objection(last);
        #1;
      end
    endtask

    function void run_gets(string suffix);
      int value;
      for (int i = 0; i < m; i++)
        uvm_config_db#(int)::set(this, $sformatf("e%0d_%s", i, suffix), "value", i);
      for (int i = 0; i < n; i++) begin
        if (!uvm_config_db#(int)::get(this, $sformatf("e%0d_", i % m), "value", value))
          `uvm_error("LOAD", "not found")
        add(value);
      end
    endfunction

    function void run_sets();
      int value;
      for (int i = 0; i < m + n; i++)
        uvm_config_db#(int)::set(this, $sformatf("e%0d_", i), "value", i);
      // One get only: each walks every entry and would count as part of the sets.
      if (!uvm_config_db#(int)::get(this, "e0_", "value", value))
        `uvm_error("LOAD", "not found")
      add(value + m + n);
    endfunction

    function void run_creates();
      uvm_factory factory = uvm_factory::get();
      load_item item;
      for (int i = 1; i < m; i++)
        factory.set_type_override_by_name($sformatf("other%0d", i), "load_item");
      for (int i = 0; i < n; i++) begin
        item = load_item::type_id::create("item");
        add(item.get_name().len() + i);
      end
    endfunction

    function void run_writes();
      load_item item = load_item::type_id::create("item");
      for (int i = 0; i < n; i++) begin
        item.data = i;
        port.write(item);
      end
    endfunction

    function void run_packs();
      uvm_packer packer = new("packer");
      for (int i = 0; i < n; i += m) begin
        int size = i + m <= n ? m : n - i;
        packer.flush();
        for (int k = 0; k < size; k++) packer.pack_field_int(32'h9e3779b9 * (i + k), 32);
        for (int k = 0; k < size; k++) add(packer.unpack_field_int(32));
      end
    endfunction

    // The first element changes with every operation and starts the sum.
    function void run_streams();
      uvm_packer from = new("from");
      uvm_packer to = new("to");
      bit bits[] = new[8 * m];
      byte bytes[] = new[m];
      int ints[] = new[(m + 3) / 4];
      uvm_bitstream_t field = '1;
      string text = {m{"x"}};
      bit unsigned bit_stream[];
      byte unsigned byte_stream[];
      int unsigned int_stream[];
      longint unsigned longint_stream[];
      for (int i = 0; i < n; i++) begin
        from.flush();
        case (load)
          "pack_bits": begin
            bits[0] = i;
            from.pack_bits(bits);
            from.get_packed_bits(bit_stream);
            to.set_packed_bits(bit_stream);
            to.unpack_bits(bits);
            add(bits[0]);
          end
          "pack_bytes": begin
            bytes[0] = i;
            from.pack_bytes(bytes);
            from.get_packed_bytes(byte_stream);
            to.set_packed_bytes(byte_stream);
            to.unpack_bytes(bytes);
            add(bytes[0]);
          end
          "pack_ints": begin
            ints[0] = i;
            from.pack_ints(ints);
            from.get_packed_ints(int_stream);
            to.set_packed_ints(int_stream);
            to.unpack_ints(ints);
            add(ints[0]);
          end
          "pack_field": begin
            field[31:0] = i;
            from.pack_field(field, 8 * m);
            from.get_packed_longints(longint_stream);
            to.set_packed_longints(longint_stream);
            field = to.unpack_field(8 * m);
            add(field[31:0]);
          end
          default: begin
            text[0] = 65 + i % 26;
            from.pack_string(text);
            from.get_packed_bytes(byte_stream);
            to.set_packed_bytes(byte_stream);
            text = to.unpack_string();
            add(text[0]);
          end
        endcase
      end
    endfunction

    task run_registers();
      load_adapter adapter = load_adapter::type_id::create("adapter");
      uvm_status_e status;
      uvm_reg_data_t value;
      block.default_map.set_sequencer(sequencer, adapter);
      block.default_map.set_auto_predict(1);
      for (int i = 0; i < n; i++) begin
        block.regs[i % m].write(status, 32'h9e3779b9 * i);
        block.regs[i % m].read(status, value);
        add(value);
      end
    endtask

    task run_env(uvm_phase phase);
      for (int i = 0; i < n; i += m) begin
        load_env_sequence s = load_env_sequence::type_id::create("seq");
        s.count = i + m <= n ? m : n - i;
        phase.raise_objection(this);
        s.start(env.agent.sequencer);
        phase.drop_objection(this);
      end
    endtask

    function void report_phase(uvm_phase phase);
      $display("LOAD %s n=%0d m=%0d time=%0t sum=%0h", load, n, m, $time, sum);
    endfunction
  endclass
endpackage

module uvm_load;
  import uvm_pkg::*;
  import uvm_load_pkg::*;
  initial run_test("load_test");
endmodule
