// uvm_object
// the class definition
// virtual class uvm_object extends uvm_void;
// // creates a new uvm_object with the given name, empty by default
// function new(string name ="");

// // utility functions
// function void print (uvm_printer printer=null);
// function void copy (uvm_object rhs, uvm_copier copier = null);
// function bit compare (uvm_object rhs, uvm_comparer comparer= null);
// function void record (uvm_recorder recorder = null);

// // These functions have to be redefined by the derived classes
// virtual function uvm_oject create(string name="");
// return null; endfunction

// virtual function get_type_name(); return ""; endfunction
// endclass
// Exercise 1
// class status_info extends uvm_object;
//     string label;
//     `uvm_object_utils(status_info)

//     // new() constructor
//     function new(string name="status_info");
//         super.new(name);
//     endfunction
// endclass

// uvm component methods for special operations
/*
// Get handle to parent uvm component that instantiated current component
extern virtual function uvm_component get_parent ();

// Get full hierarchical name of the current component
extern virtual function string get_full_name ();

// Get queue of all children instantiated under current component, not nested
extern function void get_children(ref uvm_component children[$]);

// Get handle to a child by the given name
extern function uvm_component get_child (string name);

// Used in an iterable to get the next child component handle
extern function int get_next_child (ref string name);

// Get the first child handle under current component
extern function int get_first_child (ref string name);

// Get total number of child components, not nested
extern function int get_num_children ();

// Returns 1 if there is atleast one component instantiated
extern function int has_child (string name);

// Get nested child component handle by hierarchical path
extern function uvm_component lookup (string name);

// Depth of the current component from uvm_top=0, uvm_test=1, etc
extern function int unsigned get_depth();

*/

// Example of the uvm classes
`include "uvm_macros.svh"
import uvm_pkg::*;

class apb_monitor extends uvm_component;
    `uvm_component_utils(apb_monitor)
    function new(string name = "apb_monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction
endclass

class apb_agent extends uvm_component;
    `uvm_component_utils(apb_agent)
    apb_monitor m_apb_monitor;

    function new(string name = "apb_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        m_apb_monitor = apb_monitor::type_id::create("m_apb_monitor", this);
    endfunction
endclass

class child_comp extends uvm_component;
    `uvm_component_utils(child_comp)
    function new(string name = "child_comp", uvm_component parent = null);
        super.new(name, parent);
    endfunction
endclass

class top_comp extends uvm_component;
    `uvm_component_utils(top_comp)
    child_comp m_child_comp_sa[5];
    apb_agent  m_apb_agent;

    function new(string name = "top_comp", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        foreach (m_child_comp_sa[i]) begin
            m_child_comp_sa[i] = child_comp::type_id::create($sformatf("m_child_comp_%0d", i), this);
        end
        m_apb_agent = apb_agent::type_id::create("m_apb_agent", this);
    endfunction

    virtual function void end_of_elaboration_phase(uvm_phase phase);
        uvm_component l_comp_h;
        uvm_component l_comp_q[$];

        // Get parent and print it (uvm_top is the parent of top_comp)
        l_comp_h = get_parent();
        `uvm_info("tag", $sformatf("get_parent() = %s", l_comp_h.get_full_name()), UVM_LOW)

        // Get all children and print them
        get_children(l_comp_q);
        foreach (l_comp_q[i])
            `uvm_info("tag", $sformatf("child_%0d = %s", i, l_comp_q[i].get_name()), UVM_LOW)

        // Get a specific child component and print name
        l_comp_h = get_child("m_child_comp_2");
        if (l_comp_h != null)
            `uvm_info("tag", $sformatf("Found %s", l_comp_h.get_name()), UVM_LOW)

        // Other function calls
        `uvm_info("tag", $sformatf("number of children = %0d", get_num_children()), UVM_LOW)
        `uvm_info("tag", $sformatf("has_child('abc') = %0d", has_child("abc")), UVM_LOW)
        `uvm_info("tag", $sformatf("has_child('m_apb_agent') = %0d", has_child("m_apb_agent")), UVM_LOW)
        `uvm_info("tag", $sformatf("get_depth = %0d", get_depth()), UVM_LOW)

        // Lookup failure will result in a warning without the direcct full path
        l_comp_h = lookup("m_apb_agent.m_apb_monitor");
        if (l_comp_h != null)
            `uvm_info("tag", $sformatf("Found %s", l_comp_h.get_full_name()), UVM_LOW)

        // Lookup requires full hierarchical path relative to this component
        l_comp_h = lookup("m_apb_agent.m_apb_monitor");
        if (l_comp_h != null)
            `uvm_info("tag", $sformatf("Found %s", l_comp_h.get_full_name()), UVM_LOW)
    endfunction
endclass

module tb;
    initial begin 
        run_test("top_comp");
    end
endmodule
