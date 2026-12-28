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

// uvm_component