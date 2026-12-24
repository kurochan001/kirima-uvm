// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0026 (RECORD-INT). The controls record an object with
// three integral fields of 8, 33 and 100 bits and one `uvm_record_int of 16
// bits into the text database of the library, through a text recorder that
// counts the calls of do_record_field and do_record_field_int. They print the
// counts and the attribute lines of the database. The counts should differ
// between the official release and the fix mode, and the lines should not.

`include "uvm_macros.svh"

module record_int_controls;
  import uvm_pkg::*;

  class counting_recorder extends uvm_text_recorder;
    `uvm_object_utils(counting_recorder)
    static int fields, ints;
    function new(string name = "counting_recorder");
      super.new(name);
    endfunction
    protected virtual function void do_record_field(string name, uvm_bitstream_t value,
                                                    int size, uvm_radix_enum radix);
      fields++;
      super.do_record_field(name, value, size, radix);
    endfunction
    protected virtual function void do_record_field_int(string name, uvm_integral_t value,
                                                        int size, uvm_radix_enum radix);
      ints++;
      super.do_record_field_int(name, value, size, radix);
    endfunction
  endclass

  class item extends uvm_object;
    bit [7:0] narrow = 8'h5a;
    bit [32:0] mid = 33'h1cdef0123;
    bit [99:0] wide = 100'h8_0000_0000_0000_0000_0000_0001;
    `uvm_object_utils_begin(item)
      `uvm_field_int(narrow, UVM_DEFAULT)
      `uvm_field_int(mid, UVM_DEFAULT)
      `uvm_field_int(wide, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "item");
      super.new(name);
    endfunction
    virtual function void do_record(uvm_recorder recorder);
      `uvm_record_int("direct", 16'hbeef, 16)
    endfunction
  endclass

  initial begin
    automatic string file = "record_int_controls.log";
    automatic uvm_text_tr_database db = new("db");
    automatic item it = new("it");
    uvm_tr_stream s;
    uvm_recorder r;
    int fd;
    string line;

    uvm_text_recorder::type_id::set_type_override(counting_recorder::get_type());
    // The database appends to its file; empty it first.
    fd = $fopen(file, "w");
    $fclose(fd);
    db.set_file_name(file);
    void'(db.open_db());
    s = db.open_stream("s");
    r = s.open_recorder("r");
    it.record(r);
    r.close();
    s.close();
    void'(db.close_db());
    // close_db closes the file in a process of its own; let it run, and
    // flush the file in case the simulator has not closed it yet.
    #1;
    $fflush();
    $display("UT: record_field %0d record_field_int %0d", counting_recorder::fields,
             counting_recorder::ints);
    // Print the attribute lines from their names on, leaving out the
    // instance id, which depends on the number of objects created before.
    fd = $fopen(file, "r");
    while ($fgets(line, fd) > 0) begin
      for (int i = 0; i + 5 <= line.len(); i++) begin
        if (line.substr(i, i + 4) == "NAME:") begin
          if (line.substr(i, i + 11) != "NAME:inst_id" && line.substr(0, 13) == "      SET_ATTR")
            $write("UT: %s", line.substr(i, line.len() - 1));
          break;
        end
      end
    end
    $fclose(fd);
  end
endmodule
