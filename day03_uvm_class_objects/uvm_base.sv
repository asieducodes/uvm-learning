// 1. uvm_void: empty class
virtual class uvm_void;
endclass


// 2. uvm_object: where it actually starts
virtual class uvm_object;
    extern function void print(uvm_printer print=null);
    extern function void copy(uvm_object rhs, uvm_copier copier=null);
    extern function bit compare(uvm_object rhs, uvm_comparer comparer=null);
    extern function void record(uvm_recorder recorder=null);

endclass

// 3. uvm_report_info: gives every component its reporting ability
// A report has 'severity', 'id_string', 'text_message', and 'verbosity_level'
`uvm_info ("STAT", "Status register updated", UVM_HIGH)

// severity  		: uvm_info
// id_string 		: "STAT"
// text_message 	: "Status register updated"
// verbosity_level 	: UVM_HIGH

// 4. uvm_component extends from uvm_report_object

// Challenge:
/*
For each class below, write down the full inheritance chain back to uvm_void: uvm_driver, uvm_sequence_item, and uvm_env.
uvm_void -> uvm_object -> uvm_report_object -> uvm_component -> uvm_driver
uvm_void -> uvm_object -> uvm_transaction -> uvm_sequence_item
uvm_void -> uvm_object -> uvm_report_object -> uvm_component -> uvm_env

*/