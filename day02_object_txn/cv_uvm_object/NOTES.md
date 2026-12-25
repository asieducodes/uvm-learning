**NOTES UNDER THE FIRST UVM TESTBENCH FROM CHIPVERIFY**
- A Quick Note: NOTES.md
  + The wr_en, rd_en, addr, wdata are all driven by the testbench whiles the rdata is driven by the DUT
 + The driver only drives the first group whiles the monitor will have to sample every signal to reconstruct the transaction that actually happend

- Question: If wr_en and rd_en were both high on the same clock edge, what would reg_block do, based on the code above

- Answer: It would perform the write and ignore the read, because the if (vif.wr_en) ... else if (vif.rd_en) structure checks wr_en first. In a real testbench you'd typically constrain your transaction so the two signals are never asserted together, since the DUT doesn't define meaningful behavior for that case.

- Mistake #1: Declaring the DUT's ports as individual signals instead of an interface
This works for a tiny DUT but stops scaling the moment you add a monitor or a second testbench. Every new consumer needs its own port list, and keeping them in sync becomes error-prone. Using an interface from the start avoids this.

- Mistake #2: Sampling rdata on the same cycle as rd_en
Because rdata is driven inside a clocked block, its new value only appears on the clock edge after rd_en was asserted - not on the same edge. Sample it one cycle too early and you'll capture whatever was left over from the previous operation. This one-cycle latency is exactly what a UVM monitor needs to model correctly, which UVM Monitor shows how to handle

- Why does a DUT with a fixed latency for every operation need no done signal?
Answer: The testbench always knows when an operation ends