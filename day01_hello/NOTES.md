# Day 1: UVM hello world

## What I read
- ChipVerify: UVM Tutorial, Introduction, Installation, Hello World, Class Library

## What I ran
- Setup: QuestaSim 2024.1, UVM 1.2 (switched from the default 1.1d with `vmap`), WSL + Makefile flow
- `make run` in `day01_hello`, `cv_test_example`, `cv_intro`, `cv_from_memory` -> TEST PASSED

## Experiments
| Change | What happened | Why |
| --- | --- | --- |
| constraint `x inside {[10:20]}` | It printed values between 10 and 20 | `randomize()` only picks values that satisfy the constraints |
| `UVM_HIGH` message, default verbosity | The values were not printed | A message prints only if its level <= the current threshold. Default threshold is UVM_MEDIUM (200); UVM_HIGH is 300 |
| same, with `make run VERBOSITY=UVM_HIGH` | The values printed again | `+UVM_VERBOSITY=UVM_HIGH` raised the threshold to 300 at simulation time (no recompile), so 300 <= 300 |
| `make run SEED=1` twice | Same values both times | Same seed gives the same random sequence. This is how a failing test is reproduced |
| removed `raise_objection`, no delay in the loop | Values STILL printed | The loop took zero simulation time, so it finished before UVM checked objections |
| removed `raise_objection`, `#10` in the loop | No values printed, sim ended at 0 ns | With no objection, UVM ended run_phase at time 0 and killed the waiting task |

## Interview-ready in my own words
- **uvm_object vs uvm_component:** a uvm_object is dynamic. It can be created and destroyed at any time, has no parent or place in the hierarchy, and does not run phases. Examples: uvm_sequence_item (transactions), sequences, config objects. A uvm_component is quasi-static. It is built once in build_phase, stays for the whole simulation, has a parent and a hierarchical path (e.g. uvm_test_top.env.agent), and runs phases. Examples: uvm_driver, uvm_monitor, uvm_agent, uvm_scoreboard, uvm_test.
- **Why objections exist:** UVM needs to know when the test is done. While any component holds an objection, run_phase keeps going. When the count drops to zero, UVM ends the phase. Objections only matter when run_phase consumes time: with none raised, UVM ends the phase at time 0 and kills tasks still waiting on delays or clocks.
- **Verbosity:** levels NONE=0, LOW=100, MEDIUM=200, HIGH=300, FULL=400, DEBUG=500. A message prints if its level <= the threshold, set at run time with +UVM_VERBOSITY.

## Things about a test that does nothing and reports PASS
- A test with no errors is not proof that anything was tested. My no-objection run printed TEST PASSED but checked nothing.
- Real testbenches guard against this: the scoreboard counts checked transactions and raises `uvm_error` in check_phase if the count is 0, and coverage reports show what was actually exercised.