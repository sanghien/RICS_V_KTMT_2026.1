# ============================================================================
# Makefile - RISC-V RV32I Processor (QuestaSim & Verilator)
# Cach dung:
#   make sim  MOD=alu      -> Compile, chay mo phong, luu sim/alu.log & sim/alu.wlf
#   make wave MOD=alu      -> Mo lai waveform sim/alu.wlf tren GUI QuestaSim
#   make lint MOD=alu      -> Kiem tra lint bang Verilator (chu yeu dung tren Ubuntu)
#   make clean             -> Xoa cac thu muc/file tam (work, sim, transcript)
# ============================================================================

MOD       ?= alu
SRC_FILES := $(wildcard src/*.v)
TB_FILE   := tb/tb_$(MOD).v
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
	@echo "  make sim  MOD=<ten_module>  : Compile va chay mo phong (mac dinh MOD=alu)"
	@echo "  make wave MOD=<ten_module>  : Mo lai waveform da luu"
	@echo "  make lint MOD=<ten_module>  : Lint check bang Verilator"
	@echo "  make clean                  : Don dep thu muc work/, sim/, transcript"
