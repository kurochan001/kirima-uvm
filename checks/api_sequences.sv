// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Random calls of the config database, the resource pool and the factory. Two
// libraries that behave the same print the same output for a seed. Run it with
// +TRACE to compare the trace of both databases too.
module api_sequences;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  int calls = 400;

  class node extends uvm_component;
    `uvm_component_utils(node)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
  endclass

  // Types for overrides. An override only leads to a later type of the lists
  // below, because a cycle makes the official factory call itself forever.
  class shape extends uvm_object;
    `uvm_object_utils(shape)
    function new(string name = "shape");
      super.new(name);
    endfunction
  endclass
  class circle extends shape;
    `uvm_object_utils(circle)
    function new(string name = "circle");
      super.new(name);
    endfunction
  endclass
  class disc extends circle;
    `uvm_object_utils(disc)
    function new(string name = "disc");
      super.new(name);
    endfunction
  endclass
  class square extends shape;
    `uvm_object_utils(square)
    function new(string name = "square");
      super.new(name);
    endfunction
  endclass
  class box #(int N = 1) extends shape;
    `uvm_object_param_utils(box #(N))
    function new(string name = "box");
      super.new(name);
    endfunction
  endclass

  node nodes[$];
  string scopes[] = '{"*", "a", "a.*", "a.b", "a*", "*b", "a.b*", "?.b", "c", "c.d?", "a.b.c", "",
                      "^a.b", "a.?.c", "*.c", "a+", "c.d1", "c.d2", "*d*"};
  string names[] = '{"x", "y", "speed", "x*", "mode"};
  string types[] = '{"unknown", "shape", "circle", "disc", "square"};
  uvm_object_wrapper wrappers[$];
  uvm_resource #(int) loose;

  function automatic string one_of(string list[]);
    return list[$urandom_range(list.size() - 1)];
  endfunction

  function automatic uvm_component some_node();
    int i = $urandom_range(nodes.size());
    return i == nodes.size() ? null : nodes[i];
  endfunction

  function automatic string path(uvm_component comp);
    return comp == null ? "null" : comp.get_full_name();
  endfunction

  function automatic void config_call(int n);
    uvm_component comp = some_node();
    string scope = one_of(scopes), name = one_of(names);
    int number = n;
    string text = $sformatf("t%0d", n);
    bit found;
    case ($urandom_range(9))
      0, 1, 2: begin
        $display("UT: %0d set int %s '%s' %s", n, path(comp), scope, name);
        uvm_config_db #(int)::set(comp, scope, name, n);
      end
      3: begin
        $display("UT: %0d set string %s '%s' %s", n, path(comp), scope, name);
        uvm_config_db #(string)::set(comp, scope, name, text);
      end
      4, 5, 6: begin
        found = uvm_config_db #(int)::get(comp, scope, name, number);
        $display("UT: %0d get int %s '%s' %s: %0d %0d", n, path(comp), scope, name, found, number);
      end
      7: begin
        found = uvm_config_db #(string)::get(comp, scope, name, text);
        $display("UT: %0d get string %s '%s' %s: %0d %s", n, path(comp), scope, name, found, text);
      end
      default: begin
        found = uvm_config_db #(int)::exists(comp, scope, name);
        $display("UT: %0d exists %s '%s' %s: %0d", n, path(comp), scope, name, found);
      end
    endcase
  endfunction

  function automatic void resource_call(int n);
    uvm_resource_pool pool = uvm_resource_pool::get();
    uvm_resource_types::rsrc_q_t found;
    string scope = one_of(scopes), name = one_of(names);
    int number = n;
    bit ok;
    case ($urandom_range(9))
      0, 1: begin
        $display("UT: %0d resource set '%s' %s", n, scope, name);
        uvm_resource_db #(int)::set(scope, name, n);
      end
      2: begin
        $display("UT: %0d resource override '%s' %s", n, scope, name);
        uvm_resource_db #(int)::set_override(scope, name, n);
      end
      3: begin
        $display("UT: %0d resource without a name '%s'", n, scope);
        uvm_resource_db #(int)::set_anonymous(scope, n);
      end
      4: begin
        ok = uvm_resource_db #(int)::read_by_name(scope, name, number);
        $display("UT: %0d read '%s' %s: %0d %0d", n, scope, name, ok, number);
      end
      5: begin
        ok = uvm_resource_db #(int)::read_by_type(scope, number);
        $display("UT: %0d read by type '%s': %0d %0d", n, scope, ok, number);
      end
      6: begin
        ok = uvm_resource_db #(int)::write_by_name(scope, name, n);
        $display("UT: %0d write '%s' %s: %0d", n, scope, name, ok);
      end
      7: begin
        found = pool.lookup_name(scope, name, uvm_resource #(int)::get_type(), 0);
        $display("UT: %0d lookup '%s' %s: %0d", n, scope, name, found.size());
        if (found.size() > 0) begin
          uvm_resource_base chosen = found.get($urandom_range(found.size() - 1));
          case ($urandom_range(4))
            0: pool.set_priority_name(chosen, uvm_resource_types::PRI_HIGH);
            1: pool.set_priority(chosen, uvm_resource_types::PRI_LOW);
            2: pool.set_precedence(chosen, $urandom_range(2000));
            3: pool.set_scope(chosen, one_of(scopes));
            default: begin
              pool.delete(chosen);
              // Both report that the pool does not hold the resource.
              if ($urandom_range(1)) pool.set_precedence(chosen, 5);
              else pool.set_priority_name(chosen, uvm_resource_types::PRI_HIGH);
            end
          endcase
        end
      end
      8: begin
        // A resource without a name enters the list of its type each time.
        if (loose == null || $urandom_range(3) == 0) begin
          loose = new("");
          loose.write(n);
        end
        pool.set_scope(loose, scope);
        $display("UT: %0d loose resource in '%s'", n, scope);
        if ($urandom_range(1)) pool.set_priority_type(loose, uvm_resource_types::PRI_HIGH);
        else pool.set_priority_type(loose, uvm_resource_types::PRI_LOW);
        found = pool.lookup_type(scope, uvm_resource #(int)::get_type());
        for (int i = 0; i < found.size(); i++) begin
          uvm_resource #(int) r;
          if ($cast(r, found.get(i))) $display("UT:   %s = %0d", r.get_name(), r.read());
        end
      end
      default: begin
        found = pool.lookup_scope(scope);
        $display("UT: %0d scope '%s': %0d", n, scope, found.size());
        for (int i = 0; i < found.size(); i++) begin
          uvm_resource_base r = found.get(i);
          $display("UT:   %s %s", r.get_name(), r.convert2string());
        end
      end
    endcase
  endfunction

  function automatic void factory_call(int n);
    uvm_factory factory = uvm_factory::get();
    int i = $urandom_range(types.size() - 1), j = $urandom_range(wrappers.size() - 1);
    string from = types[i], to = types[$urandom_range(types.size() - 1, i)];
    string scope = one_of(scopes);
    uvm_object_wrapper a = wrappers[j];
    uvm_object_wrapper b = wrappers[$urandom_range(wrappers.size() - 1, j)];
    uvm_object made;
    uvm_object_wrapper found;
    case ($urandom_range(9))
      0: begin
        bit replace = $urandom;
        $display("UT: %0d type override %s by %s %0d", n, from, to, replace);
        factory.set_type_override_by_name(from, to, replace);
      end
      1: begin
        bit replace = $urandom;
        $display("UT: %0d type override %s by %s %0d", n, a.get_type_name(), b.get_type_name(), replace);
        factory.set_type_override_by_type(a, b, replace);
      end
      2: begin
        $display("UT: %0d instance override %s by %s '%s'", n, from, to, scope);
        factory.set_inst_override_by_name(from, to, scope);
      end
      3: begin
        $display("UT: %0d instance override %s by %s '%s'", n, a.get_type_name(), b.get_type_name(), scope);
        factory.set_inst_override_by_type(a, b, scope);
      end
      4, 5: begin
        made = factory.create_object_by_type(a, scope, "made");
        $display("UT: %0d create %s in '%s': %s", n, a.get_type_name(), scope,
                 made == null ? "null" : made.get_type_name());
      end
      6, 7: begin
        made = factory.create_object_by_name(from, scope, "made");
        $display("UT: %0d create %s in '%s': %s", n, from, scope,
                 made == null ? "null" : made.get_type_name());
      end
      8: begin
        found = factory.find_override_by_type(a, scope);
        $display("UT: %0d find %s in '%s': %s", n, a.get_type_name(), scope,
                 found == null ? "null" : found.get_type_name());
      end
      default: begin
        found = factory.find_override_by_name(from, scope);
        $display("UT: %0d find %s in '%s': %s", n, from, scope,
                 found == null ? "null" : found.get_type_name());
      end
    endcase
  endfunction

  function automatic node make(string name, uvm_component parent);
    node made = new(name, parent);
    nodes.push_back(made);
    return made;
  endfunction

  initial begin
    automatic node a = make("a", null), b = make("b", a), c = make("c", null);
    void'(make("c", b));
    void'(make("d1", c));
    void'(make("d2", c));
    wrappers = '{shape::get_type(), circle::get_type(), disc::get_type(), square::get_type(),
                 box #(1)::get_type(), box #(2)::get_type()};
    void'($value$plusargs("CALLS=%d", calls));
    if ($test$plusargs("TRACE")) begin
      uvm_config_db_options::turn_on_tracing();
      uvm_resource_db_options::turn_on_tracing();
    end
    for (int n = 0; n < calls; n++) begin
      case ($urandom_range(4))
        0, 1: config_call(n);
        2, 3: resource_call(n);
        default: factory_call(n);
      endcase
    end
    uvm_resource_pool::get().dump(1);
    uvm_resource_pool::get().dump_get_records();
    uvm_factory::get().print(1);
    // The random state shows objects that were created on the way.
    $display("UT: random %h", $urandom);
    begin
      automatic shape last = new("last");
      $display("UT: instances %0d", last.get_inst_id());
    end
    $finish;
  end
endmodule
