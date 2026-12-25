// Day 1: first UVM test on Questa 2024.1 / UVM 1.2
`include "uvm_macros.svh"
import uvm_pkg::*;

class t extends uvm_test;
  `uvm_component_utils(t)

  rand bit [7:0] x;
  constraint c { x > 100; }

  covergroup cg;
    coverpoint x;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg = new();
  endfunction

  task run_phase(uvm_phase phase);   // argument must be named "phase" (Questa vlog-2911)
//    phase.raise_objection(this);
    repeat (5) begin
      #10
      void'(randomize());
      cg.sample();
      `uvm_info("T", $sformatf("x=%0d", x), UVM_LOW)
    end
   // phase.drop_objection(this);
  endtask
endclass

module tb;
  initial run_test("t");
endmodule
