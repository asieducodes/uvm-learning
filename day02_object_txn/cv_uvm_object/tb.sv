`include "uvm_macros.svh"
import uvm_pkg::*;

// Interface for the DUT
interface reg_if(input int clk); // clk is passed through the interface's port list since every signal inside is timed to relative to it
    logic       rst_n; // an active low rest, the DUT clears its outputs when this is driven low
    logic       wr_en; // one cycle pulse telling the DUT to perform write operation
    logic       rd_en; // one cycle pulse telling the DUT to perform read operation
    logic [3:0] addr; // a 6 bit address enough to select one of the 64 register locations
    logic [7:0] wdata; // the byte to write, driven by the testbench
    logic [7:0] rdata; // the byte to read back, driven by the DUT one cycle after rd_en
/*
 A Quick Note: NOTES.md
 The wr_en, rd_en, addr, wdata are all driven by the testbench whiles the rdata is driven by the DUT
 The driver only drives the first group whiles the monitor will have to sample every signal to reconstruct the transaction that actually happend
*/
endinterface


// The DUT Module
/*
With the interface defined, the DUT connects to it through a single port - the interface handler, instead of a long list of signals 
*/
module reg_block (reg_if vif);
    logic[7:0] mem [0:15]; // 64 memory locations each with a byte sized
    always @ (posedge vif.clk or negedge vif.rst_n) begin 
        // the rst_n begin asserted
        if (!vif.rst_n) begin 
            vif.rdata <= 8'h00;
        end
        else begin 
            if(vif.wr_en)
                mem[vif.addr] <= vif.wdata; // if wr_en, wdata should be held in the memory location
        end
        else if (vif.rd_en) begin 
            vif.rdata <= mem[vif.addr];
        end
    end

endmodule

// uvm_transaction
class reg_transaction extends uvm_sequence_item;
rand bit wr_en;
rand bit rd_en;
//rand bit idle;
rand bit[3:0] addr;
rand bit[7:0] wdata;
bit[7:0] rdata;

// constraint
constraint wr_xor_rd_c {
    wr_en != rd_en;
}
// constraint one_op_c {
//     (wr_en + rd_en + idle) == 1;
// }
`uvm_component_utils_begin(reg_transaction)
    `uvm_field_int(wr_en, UVM_ALL_ON)
    `uvm_field_int(rd_en, UVM_ALL_ON)
     `uvm_field_int(addr, UVM_ALL_ON)
    `uvm_field_int(wdata , UVM_ALL_ON)
     `uvm_field_int(wr_en,UVM_ALL_ON)
    //`uvm_field_int(rd_en, UVM_ALL_ON)

`uvm_component_utils_end

function new(string name="reg_transaction");
    super.new(name);
endfunction
endclass

// UVM DRIVER
class reg_driver extends uvm_driver;
    `uvm_component_utils(reg_driver)
    virtual reg_if vif;
    function new(string name="reg_driver", uvm_component parent);
        super.new(name,parent);
    endfunction
    // get the interface handle
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual reg_if)::get(this,"","vif",vif))begin 
            `uvm_fatal(get_type_name(), "Didn't get handle to virtual interface reg_if")
        end
    endfunction
    // run phase
    virtual task run_phase(uvm_phase phase);
        reg_transaction tr;
        @(posedge vif.rst_n);
        forever begin 
            // 1. Get next item from the sequencer
            seq_item_port.get_next_item(tr);
            // 2. Drive request signals, then wait for the DUT to work on them
            @(posedge vif.clk);
            vif.wr_en <= tr.wr_en;
            vif.rd_en <= tr.rd_en;
            vif.addr <= tr.addr;
            vif.wdata <= tr.wdata;
            @(posedge vif.clk);
            // Clear the request now that the DUT has sampled it once so it does not repeat
            vif.wr_en <= 0;
            vif.rd_en <= 0;
            // 3. For a read, rdata is not valid until one cycle later
            if(tr.rd_en) begin 
                @(posedge vif.clk);
                tr.rdata = vif.rdata;
            end
            // 4. Tell the sequencer this item is done 
            seq_item_port.item_done();
        end
    endtask
        // task using get() and put()
        // virtual task run_phase(uvm_phase phase);
        //     reg_transaction tr;
        //     forever begin 
        //         // 1. Finish item in the sequence is unblocked here: immediately
        //         seq_item_port.get(tr);

        //         // 2. Drive the signals to the interface
        //         @(posedge vif.clk);
        //         vif.wr_en <= tr.wr_en;
        //         vif.rd_en <= tr.rd_en;
        //         vif.addr <= tr.addr;
        //         vif.wdata <= tr.wdata;

        //         // 3. Indicate the item has actually finished, separately from the step 1
        //         seq_item_port.put(tr);
        //     end
        // endtask
endclass


// UVM MONITOR

class reg_monitor extends uvm_monitor;
    `uvm_component_utils(reg_monitor)
    unsigned int tr_count = 0;
    // transaction handle
    virtual reg_transaction tr;
    // analysis port for the monitor
    uvm_analysis_port #(reg_transaction) mon_analysis_port;
    function new(string name="reg_monitor", uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon_analysis_port = new("mon_analysis_port",this);
        if (!uvm_config_db #(virtual reg_if)::get(this,"","vif",vif)) begin 
            `uvm_error(get_type_name(), "Didn't get handle to virtual interface reg_if")
        end
    endfunction
    // run phase: to monitor and not to drive the transaction
    virtual task run_phase (uvm_phase phase);
        reg_transaction tr;
        forever begin 
            @(posedge vif.clk);
            if(vif.wr_en) begin 
                tr = reg_transaction::type_id::create("tr",this);
                tr.wr_en = 1;
                tr.addr = vif.addr;
                tr.wdata = vif.wdata;
                tr_count++;
                `uvm_info(get_type_name(), $sformatf("Captured transaction = %0d", tr_count), UVM_LOW)
                mon_analysis_port.write(tr);
                
            end
            else if (vif.rd_en) begin 
                tr = reg_transaction::type_id::create("tr", this);
                tr.rd_en = 1;
                tr.addr = vif.addr;
            end
            // rdata is not valid until one cycle after rd_en, same as the driver waits
            tr.rdata = vif.rdata;
            tr_count++;
            `uvm_info(get_type_name(), $sformatf("Captured transaction = %0d", tr_count), UVM_LOW)
            mon_analysis_port.write(tr);
    
        end

    endtask

endclass

// Additional notes about the uvm knobs
// bit enable_check = 1;
// bit enable_coverage = 1;

// virtual task run_phase(uvm_phase phase);
//     ```
//     if (enable_check)
//         check_protocol(tr);
//     if (enable_coverage)
//         cg_trans.sample();


// uvm_config_db #(bit)::set(this, "*.agt0.monitor", "enable_check", 0);
// uvm_config_db #(bit)::set(this, "*.agt0.monitor", "enable_coverage", 0);
// endtask