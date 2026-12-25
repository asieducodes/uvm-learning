`include "uvm_macros.svh"
import uvm_pkg::*;



class my_test extends uvm_test;
    `uvm_component_utils(my_test)
    // constructor
    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
    endfunction

    task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    #10;
    `uvm_info("seth-msg", $sformatf("Hello from %s","Asiedu Seth Osei"), UVM_LOW)
    phase.drop_objection(this);
    endtask
endclass

module tb;
initial begin 
    run_test("my_test");
end
endmodule
