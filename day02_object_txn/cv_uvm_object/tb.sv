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

 //uvm_subscriber class 
 virtual class uvm_subscriber #(type T = int) extends uvm_component;
    typedef uvm_subscriber #(T) this_type;
    uvm_analysis_imp #(T, this_type) analysis_export;
    function new(string name, uvm_component parent);
    super.new(name, parent);
    analysis_export = new("analysis_imp", this);
    endfunction
    pure virtual function void write(T t);
 endclass


// reg_coverage
class reg_coverage extends uvm_subscriber #(reg_transaction);
    `uvm_component_utils(reg_coverage)
    covergroup cg_reg_transaction;
        coverpoint trans.addr;
        coverpoint trans.wr_en;
        coverpoint trans.rd_en;
    endgroup

    reg_transaction trans; // an instance of the transaction
    function new(string name, uvm_component parent);
        super.new(name,parent);
        cg_reg_transaction = new();
    endfunction

    virtual function void write(reg_transaction t);
        trans = t;
        cg_reg_transaction.sample();
    endfunction
endclass

// connecting the monitor to the subscriber
// virtual function void connect_phase(uvm_phase phase);
//     super.connect_phase(phase);
//     m_monitor.mon_analysis_port.connect(m_coverage.analysis_export);
// endfunction

// Sequencer
// connecting the sequencer to the reg_driver
virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    m_sequencer = uvm_sequencer #(reg_transaction)::type_id::create("m_sequencer", this);
    m_driver = reg_driver::type_id::create("m_driver", this);
endfunction

virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    // connect the driver's seq_item_port to the sequencer's seq_item_export
    m_driver.seq_item_port.connect(m_sequencer.seq_item_export );
endfunction

// custom sequencer
class reg_sequencer extends uvm_sequencer #(reg_transaction);
    `uvm_component_utils(reg_sequencer)
    // field for maximum transactions
    int max_transactions = 100;
    function new(string name="reg_sequencer", uvm_component parent);
        super.new(name,parent);
    endfunction
endclass

// p_sequencer and m_sequencer
class reg_limited_sequence extends uvm_sequence #(reg_transaction);
    `uvm_object_utils(reg_limited_sequence)
    `uvm_declare_p_sequencer(reg_sequencer)
    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction

    virtual task body();
        // max_transactions only exists in reg_sequencer so p_sequencer is needed
        repeat(p_sequencer.max_transactions) begin 
            req = reg_transaction::type_id_create("req");
            start_item(req);
            if (!req.randomize()) `uvm_error("SEQ", "Randomization Failed")
            finish_item(req);
        end
    endtask
endclass

// Sequence 
class reg_sequence extends uvm_sequence #(reg_transaction);
    `uvm_object_utils(reg_sequence)

    function new(string name = "reg_sequence");
        super.new(name);
    endfunction
    // writing the body(): where the stimulus actually stays
    virtual task body();
        repeat(5) begin 
            req = reg_transaction::type_id::create("req");
            start_item(req);
            assert(req.randomize() with {wr_en == 1};);
            finish_item(req);
        end
    endtask
endclass

/* Starting a specific sequencer

reg_sequence seq;
seq = reg_sequence::type_id::create("reg_sequence");
seq.start(m_sequence);
*/

// using a pre_body and post_body to raise objections 
class reg_sequence extends uvm_sequence;
    `uvm_object_utils(reg_sequencer)
    function new(string name);
        super.new(name);
    endfunction
    virtual task pre_body();
        uvm_phase starting_phase = get_starting_phase();
        if(starting_phase != null)
            starting_phase.raise_objection(this);
    endtask
    int unsigned num_of_txn = 5;
    virtual task body();
        repeat(num_of_txn);
        req = reg_transaction.type_id::create("req"); // creating
        start_item( req);
        assert(req.randomize());
        finish_item(req);

    endtask
      virtual task post_body();
        uvm_phase starting_phase = get_starting_phase();
        if(starting_phase != null)
         `uvm_info("logs", $sformatf("Sent %0d transactions", num_of_txn), UVM_LOW)
            starting_phase.drop_objection(this);
    endtask

endclass

// Setting a default sequence
// uvm_config_db #(uvm_object_wrapper)::set(this, "<sequencer_instance_path>.run_phase",
// "default_sequence", reg_sequence::type_id::get());

class reg_agent extends uvm_agent;
    `uvm_component_utils(reg_agent)
    // Declare handles foe every component
    reg_driver m_driver;
    reg_monitor m_monitor;
    reg_sequencer m_sequencer;
    reg_coverage m_coverage;

    // bit for building the coverage
    bit enable_coverage;

    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if(get_is_active()) begin 
            m_driver = reg_driver::type_id::create("m_driver");
            m_sequencer = reg_sequencer::type_id::create("m_sequencer");
        end
        else begin 
            m_monitor = reg_monitor::type_id::create("m_monitor");
           if (enable_coverage) 
            m_coverage = reg_coverage::type_id::create("m_coverage")
        end
    endfunction

    // connect_phase: to connect the components
    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        if(get_is_active()) begin 
            m_driver.seq_item_port.connect(m_sequencer.seq_item_export);
        end
        else begin 
            if (enable_coverage)
                m_monitor.mon_analysis_port.connect(m_coverage.analysis_export);
        end
    endfunction

endclass

// The scoreboard for the reg_block
class reg_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(reg_scoreboard)
    // declare an analysis implementation port
    uvm_analysis_imp #(reg_transaction, reg_scoreboard);
    // fields for the memory block
    bit[7:0] expected_mem[16];
    bit      written [16];
    int unsigned mismatches = 0;
    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap_imp = new("ap_imp", this);
    endfunction

    virtual function void write(reg_transaction tr);
        if(tr.wr_en) begin 
            expected_mem[tr.addr] = tr.wdata;
            written[tr.addr] = 1;
        end
        else if(tr.rd_en) begin 
            if(!written[tr.addr]) begin 
                `uvm_info(get_type_name(),$sformatf("addr=%0d read before any write skipping check",tr.addr), UVM_LOW)
            end
            else if(tr.rdata != expected_mem[tr.addr]) begin
            `uvm_error(get_type_name(),$sformatf("Mismatch at addr=%0d expected=%0h actual=%0h",tr.addr, expected_mem[addr], tr.rdata))
            mismatches++;
            end 
            end
        else begin 
            `uvm_info(get_type_name(), $sformatf("addr=%0d matched: 0x%0h",tr.addr,tr.rdata))
        end
    endfunction
    virtual function void report_phase(uvm_phase phase);
        //super.report_phase(phase);
        `uvm_info(get_type_name(),$sformatf("Total Mismatches: %0d",mismatches), UVM_LOW)
    endfunction
endclass

// reg_env
class reg_env extends uvm_env;
    `uvm_component_utils(reg_env)
    reg_agent m_agent;
    reg_scoreboard m_scoreboard;
    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        m_agent = reg_agent::type_id::create("m_agent", this);
        m_scoreboard = reg_scoreboard::type_id::create("m_scoreboard", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        m_agent.m_monitor.mon_analysis_port.connect(m_scoreboard.ap_imp);
    endfunction
endclass

// uvm_test
class reg_test extends uvm_test;
    `uvm_component_utils(reg_test)
    reg_env m_top_env;
    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        m_top_env = reg_env::type_id::create("m_top_env", this);
    endfunction

    virtual function void end_of_elaboration_phase(uvm_phase phase);
        uvm_top.print_topology();
    endfunction
    // start a sequence in run_phase
    virtual task run_phase(uvm_phase phase);
        reg_sequence m_seq = reg_sequence::type_id::create("m_seq");
        phase.raise_objection(this);
        m_seq.start(m_top_env.m_agent.m_sequencer);
        phase.drop_objection();
    endtask

    // setting a real default sequence
    function void start_of_simulation_phase(uvm_phase phase);
        super.start_of_simulation_phase(phase);
        uvm_config_db #(uvm_object_wrapper)::set(this,"m_top_env.m_agent.m_sequencer.run_phase","default_sequence",reg_sequence::type_id::get());
    endfunction
endclass

// A derivative sequence
class reg_write_only_sequence extends reg_sequence;
    `uvm_object_utils(reg_write_only_sequence)
    function new(string name);
        super.new(name);
    endfunction
    virtual task body();
        repeat(5) begin 
            req = reg_transaction::type_id::create("req");
            start_item(req);
            assert(req.randomize() with {wr_en == 1;});
            finish_item(req);
        end
    endtask
endclass

// Derivative test
class reg_write_only_test extends reg_test;
    `uvm_component_utils(reg_write_only_test)
    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_phase(uvm_phase phase);
        reg_write_only_sequence m_seq = reg_write_only_sequence::type_id::create("m_seq");
        phase.raise_objection(this);
        m_seq.start(m_top_env.m_agent.m_sequencer);
        phase.drop_objection(this);
    endtask
endclass
// a derivative test for re_read_only_test & reg_read_only_sequence
class reg_read_only_sequence extends reg_sequence;
    `uvm_object_utils(reg_read_only_sequence)
    function new(string name);
        super.new(name);
    endfunction
    virtual task body();
        repeat(5) begin 
            req = reg_transaction::type_id::create("req");
            start_item(req);
            assert(req.randomize() with {rd_en == 1;});
            finish_item(req);
        end
    endtask
endclass
class reg_read_only_test extends reg_test;
    `uvm_component_utils(reg_read_only_test)
    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_phase(uvm_phase phase);
        reg_write_only_sequence m_seq = reg_read_only_sequence::type_id::create("m_seq");
        phase.raise_objection(this);
        m_seq.start(m_top_env.m_agent.m_sequencer);
        phase.drop_objection(this);
    endtask
endclass
module tb_top;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    bit clk;
    always #10 clk = ~clk;
    reg_if reg_if0(clk);
    reg_block dut0(reg_if0);
initial begin
    uvm_config_db #(virtual reg_if)::set(null, "uvm_test_top.*","vif", reg_if0);
    run_test("reg_t est");
end
// VCD Waveform
initial begin 
    $dumpfile("dump.vcd");
    $dumpvars;
end
endmodule