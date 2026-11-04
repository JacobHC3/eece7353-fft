RTL     := $(wildcard rtl/*.v)
TB      ?= tb_template
TOP     ?= fft64_top
VEC_DIR ?= vectors
SIM_DIR := sim

.PHONY: help sim waves lint vectors

help:
	@echo "make vectors                 generate test vectors from model/fft_model.py"
	@echo "make sim TB=tb_<block>       compile and run tb/tb_<block>.v against rtl/*.v"
	@echo "make sim TB=... WAVES=1      same, and dump sim/tb_<block>.vcd"
	@echo "make waves TB=tb_<block>     open the dump in GTKWave"
	@echo "make lint TOP=<module>       Verilator lint of rtl/*.v with <module> as top"

$(SIM_DIR):
	mkdir -p $(SIM_DIR)

sim: | $(SIM_DIR)
	iverilog -g2005 -Wall -I rtl -o $(SIM_DIR)/$(TB).vvp tb/$(TB).v $(RTL)
	vvp -n $(SIM_DIR)/$(TB).vvp +VEC_DIR=$(VEC_DIR) $(if $(WAVES),+WAVES +VCD=$(SIM_DIR)/$(TB).vcd) | tee $(SIM_DIR)/$(TB).log
	@grep -q "TEST PASSED" $(SIM_DIR)/$(TB).log

waves:
	gtkwave $(SIM_DIR)/$(TB).vcd &

lint:
	verilator --lint-only -Wall -Irtl --top-module $(TOP) $(RTL)

vectors:
	python3 model/fft_model.py --out $(VEC_DIR)
