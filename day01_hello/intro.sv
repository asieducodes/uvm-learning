// Introduction to UVM coding
// We have the two components: uvm_object (dynamic components) and uvm_component ( static components)
// UVM sequences: introduces the concepts of sequences
// Building complex stimulus from simple sequences

class test_sequence extends uvm_sequence #(my_transaction);
// create individual sequences
    read_sequence read_seq;
    write_sequence write_seq;

    virtual task body();
        read_seq = read_sequence::type_id::create("read_seq");
        write_seq = write_sequence::type_id::create("write_seq");

        // Compose complex patterns: W->R->R->W
        write_seq.start(m_sequencer);
        read_seq.start(m_sequencer);
        read_seq.start(m_sequencer);
        write_seq.start(m_sequencer);
    endtask
endclass

// An example of uvm_sequence_item
class apb_transaction extends uvm_sequence_item;
    rand bit[31:0] addr;    // address to access
    rand bit[31:0] data;    // data to write / read
    rand bit write; // 1 = write, 0 = read
    // UVM automation macro for print/copy/compare
    `uvm_object_utils_begin(apb_transaction)
        `uvm_field_int(addr, UVM_ALL_ON)
        `uvm_field_int(data, UVM_ALL_ON)
        `uvm_field_int(write, UVM_ALL_ON)
    `uvm_object_utils_end
endclass

// Example: Monitor broadcasts transactions to scoreboard and coverage
class my_monitor extends uvm_monitor;
    // Analysis port for broadcasting
    uvm_analysis_port #(apb_transaction) ap;

    virtual task run_phase(uvm_phase phase);
        apb_transaction tx;
        forever begin 
            tx = observe_interface();
        // broadcast to all subscribers
            ap.write(tx);
        end

    endtask

endclass