# ============================================================================
# Makefile - RISC-V RV32I Processor (Single-Cycle & Pipeline 5 tang)
# Cach dung:
#   make sim  MOD=alu                  -> Tu tim tb_alu.v trong tb/common, single_cycle, pipeline
#   make sim  MOD=riscv_top            -> Chay mo phong Single-Cycle
#   make sim  MOD=riscv_pipeline_top   -> Chay mo phong Pipeline 5 tang
#   make wave MOD=riscv_top            -> Mo lai waveform sim/riscv_top.wlf tren GUI QuestaSim
#   make lint                          -> Kiem tra lint toan bo RTL bang Verilator (Ubuntu)
#   make clean                         -> Xoa cac thu muc/file tam (work, sim, transcript)
# ============================================================================

MOD       ?= riscv_top
SRC_FILES := $(wildcard src/common/*.v src/single_cycle/*.v src/pipeline/*.v)
TB_FILE   := $(firstword $(wildcard tb/common/tb_$(MOD).v tb/single_cycle/tb_$(MOD).v tb/pipeline/tb_$(MOD).v))
LOG_FILE  := sim/$(MOD).log
WLF_FILE  := sim/$(MOD).wlf

ifeq ($(OS),Windows_NT)
    SHELL      := cmd.exe
    MKDIR_WORK = if not exist work vlib work
    MKDIR_SIM  = if not exist sim mkdir sim
    CLEAN_CMD  = if exist work rmdir /s /q work & if exist sim rmdir /s /q sim & if exist transcript del /q transcript
else
    MKDIR_WORK = test -d work || vlib work
    MKDIR_SIM  = mkdir -p sim
    CLEAN_CMD  = rm -rf work sim transcript *.wlf obj_dir
endif

.PHONY: all sim compile wave lint clean help

all: sim

compile:
ifeq ($(TB_FILE),)
	$(error Khong tim thay testbench tb_$(MOD).v trong tb/common, tb/single_cycle hay tb/pipeline)
endif
	$(MKDIR_WORK)
	vlog -work work $(SRC_FILES) $(TB_FILE)

sim: compile
	$(MKDIR_SIM)
	vsim -c -voptargs="+acc" -l $(LOG_FILE) -wlf $(WLF_FILE) -do "log -r /*; run -all; quit -f" work.tb_$(MOD)

wave:
	vsim -view $(WLF_FILE) -do "add wave -r /*"

lint:
	verilator --lint-only -Wall $(SRC_FILES)

clean:
	$(CLEAN_CMD)

help:
	@echo "Cac lenh ho tro:"
	@echo "  make sim  MOD=<ten_module>  : Compile va chay mo phong (vd: alu, riscv_top, riscv_pipeline_top)"
	@echo "  make wave MOD=<ten_module>  : Mo lai waveform da luu"
	@echo "  make lint                   : Lint check toan bo RTL bang Verilator"
	@echo "  make clean                  : Don dep thu muc work/, sim/, transcript"
