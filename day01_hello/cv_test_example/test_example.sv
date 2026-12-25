// // `include "uvm_macros.svh"
// // // import all uvm pkgs
// // import uvm_pkg::*;
// // // module test;
// // // initial begin 
// // //     // printing with the uvm_info()
// // //     `uvm_info("TEST NAME", "UVM environment is ready", UVM_LOW)
// // // end
// // // endmodule

// // // hello world testing with uvm_env and uvm_test
// // // uvm_test owns the uvm_env in a way ( test extends from thw uvm_test etc)

// // // 1. Creating the base test
// // class seth_uvm_test extends uvm_test;
// //     // reguster the component using a uvm factory macro
// //     `uvm_component_utils(bast_test)
// //     // now we declare a handle to the environment
// //     my_env m_top_env;
// //     // using the new() constructor
// //     function new(string name, uvm_component parent = null);
// //         super.new(name,parent);
// //     endfunction
// //     virtual function void build_phase(uvm_phase phase);
// //         m_top_env = my_env::type_id::create("my_top_env",this);
// //     endfunction: build_phase

// //     // Print: the end_of_elaboration phase
// //     virtual function void end_of_elaboration_phase(uvm_phase phase);
// //         uvm_top.print_topology();
// //     endfunction:end_of_elaboration_phase
// // endclass

// // import uvm_pkg::*;
// // `include "uvm_macros.svh"


// // // Environment class
// // class my_env extends uvm_env;
// //     `uvm_component_utils(my_env)

// //     function new(string name, uvm_component parent);
// //         super.new(name,parent);
// //     endfunction
// //     // build phase
// //     virtual function void build_phase(uvm_phase phase);
// //         super.build_phase(phase);
// //     endfunction

// //     // task for the run phase
// //     task run_phase(uvm_phase phase);
// //         `uvm_info(get_name(), $sformatf("Hello Seth's UVM | Simulation has started."), UVM_LOW);
// //     endtask

// // endclass



// // // Creating the test class
// // class seth_uvm_test extends uvm_test;
// //     // register the uvm component through the macro
// //     `uvm_component_utils(seth_uvm_test)
// //     // an instance of the uvm_env
// //     my_env my_top_env;

// //     // calling the super method
// //     function new(string name, uvm_component parent = null);
// //         super.new(name,parent);
// //     endfunction
// //     // building phase
// //     virtual function void build_phase(uvm_phase phase);
// //         super.build_phase(phase);
// //         // use the environment instance
// //         my_top_env = my_env::type_id::create("seth_uvm", this);
// //     endfunction
// //     // function to print the end_of_elaboration phase
// //     virtual function void end_of_elaboration_phase(uvm_phase phase);
// //         uvm_top.print_topology();
// //     endfunction
// // endclass



// // // top module
// // module tb;
// //     import uvm_pkg::*;
// //     `include "uvm_macros.svh"
// //     initial begin 
// //         run_test("seth_uvm_test");
// //     end

// // endmodule


// // Example to print: Done for the first day

// // A simple uvm_test and uvm_env

// import uvm_pkg::*;

// `include "uvm_macros.svh"


// //1. Environment class
// class my_env extends uvm_env;
//     `uvm_component_utils(my_env)

//     function new(string name, uvm_component parent);
//         super.new(name,parent);
//     endfunction

//     virtual function void build_phase(uvm_phase phase);
//         super.build_phase(phase);
//     endfunction

//     task run_phase(uvm_phase phase);
//         `uvm_info(get_name(), $sformatf("Hello UVM | DV Engineer started"), UVM_LOW)
//     endtask
// endclass


// //2. test class
// class my_test extends uvm_test;
//     `uvm_component_utils(my_test)
//     my_env my_top_env;

//     function new(string name, uvm_component parent = null);
//     super.new(name,parent);

//     endfunction
//     virtual function void build_phase(uvm_phase phase);
//         super.build_phase(phase);
//         my_top_env = my_env::type_id::create("my_top_env", this);
//     endfunction
//     virtual function void end_of_elaboration_phase(uvm_phase phase);
//         uvm_top.print_topology();
//     endfunction
// endclass

// // top module

// module tb_top;
//     import uvm_pkg::*;
//     `include "uvm_macros.svh"
//     initial begin 
//         run_test("my_test");
//     end

// endmodule

// Example of uvm_monitor being used
`include "uvm_macros.svh"
import uvm_pkg::*;
class my_monitor extends uvm_monitor;
virtual my_if vif;
uvm_analysis_port #(my_txn) ap; // For broadcasting
`uvm_component_utils(my_monitor) // Registering the component

function new(string name, uvm_component parent);
    super.new(name,parent);
endfunction

// build phase 
virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
    if (!uvm_config_db #(virtual my_if)::get(this,"","vif", vif))
        `uvm_fatal("NOVIF","Virtual Interface not set")
endfunction

// run_phase
task run_phase(uvm_phase);
forever begin 
    my_txn txn = my_txn::type_id::create("txn");
end
endtask
endclass

// UVM_ENV

class my_env extends uvm_env;
    my_agent agent;
    my_scb scb;
    `uvm_component_utils(my_env)

    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction

    // build phase
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agent = my_agent::type_id::create("agent", this);
        scb = my_scb::type_id::create("scb", this);
    endfunction
    function void connect_phase(uvm_phase phase);
        agent.mon.ap.connect(sb.analysis_port); 
    endfunction

endclass