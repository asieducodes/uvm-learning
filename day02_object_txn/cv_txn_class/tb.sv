uvm_object
the class definition
virtual class uvm_object extends uvm_void;
// creates a new uvm_object with the given name, empty by default
function new(string name ="");

// utility functions
function void print (uvm_printer printer=null);
function void copy (uvm_object rhs, uvm_copier copier = null);
function bit compare (uvm_object rhs, uvm_comparer comparer= null);
function void record (uvm_recorder recorder = null);

// These functions have to be redefined by the derived classes
virtual function uvm_oject create(string name="");
return null; endfunction

virtual function get_type_name(); return ""; endfunction
endclass
Exercise 1
class status_info extends uvm_object;
    string label;
    `uvm_object_utils(status_info)

    // new() constructor
    function new(string name="status_info");
        super.new(name);
    endfunction
endclass