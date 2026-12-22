# common.mk: shared Questa + UVM 1.2 flow.
# Each folder has a small Makefile that sets TOP (if needed) and includes this file.
#   make run                      compile + simulate + PASSED/FAILED
#   make run SEED=1               fixed seed
#   make run VERBOSITY=UVM_HIGH   more messages
#   make run TEST=my_test         pick a UVM test
#   make gui                      Questa GUI with waveforms
#   make clean                    delete generated files

# Tool names (.exe because Questa runs on Windows; on Linux: make VSIM=vsim ...)
VLIB ?= vlib.exe
VMAP ?= vmap.exe
VLOG ?= vlog.exe
VSIM ?= vsim.exe

TOP       ?= tb
TEST      ?=
SEED      ?= random
VERBOSITY ?= UVM_MEDIUM
UVM_HOME  ?= C:/questasim64_2024.1/uvm-1.2

SIM_ARGS = -L mtiUvm work.$(TOP) -sv_seed $(SEED) +UVM_VERBOSITY=$(VERBOSITY) \
           $(if $(TEST),+UVM_TESTNAME=$(TEST))

# A run fails if the log has a UVM error/fatal message, a non-zero UVM count,
# or a Questa "** Error" / "** Fatal" line.
FAIL_PATTERN = UVM_(ERROR|FATAL) [^:]|UVM_(ERROR|FATAL) :[[:space:]]*[1-9]|\*\* (Error|Fatal)|Errors: [1-9]

.PHONY: all compile run gui clean

all: run

work:
	$(VLIB) work
	$(VMAP) mtiUvm $(UVM_HOME)

compile: work
	$(VLOG) -sv -L mtiUvm -f files.f

run: compile
	$(VSIM) -c $(SIM_ARGS) -l sim.log -do "run -all; quit -f"
	@if grep -qE '$(FAIL_PATTERN)' sim.log; then echo "TEST FAILED (see sim.log)"; exit 1; else echo "TEST PASSED"; fi

gui: compile
	$(VSIM) -voptargs=+acc $(SIM_ARGS) -do "add wave -r /*; run -all"

clean:
	rm -rf work transcript modelsim.ini sim.log *.wlf
