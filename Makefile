SHELL := /bin/bash

TOP      ?= tb_apb3_cdc_fifo
REPO_ROOT := $(CURDIR)
BUILD_DIR := $(REPO_ROOT)/build
LOG_DIR   := $(REPO_ROOT)/log

XVLOG := xvlog
XELAB := xelab
XSIM  := xsim

# Automatically collect existing directories & .sv files
INC_DIR := $(if $(wildcard $(REPO_ROOT)/include),-i $(REPO_ROOT)/include,)
IF_FILES := $(wildcard $(REPO_ROOT)/interface/*.sv)
SRC_FILES := $(wildcard $(REPO_ROOT)/source/*.sv)
TB_FILES  := $(wildcard $(REPO_ROOT)/testbench/*.sv)
ALL_FILES := $(IF_FILES) $(SRC_FILES) $(TB_FILES)

.PHONY: help simulate sim gui clean

help:
	@echo "Usage:"
	@echo "  make simulate                  # Run $(TOP)"
	@echo "  make simulate TOP=my_tb        # Run a different testbench"
	@echo "  make gui TOP=tb_apb3_cdc_fifo  # Run in Vivado xsim GUI"
	@echo "  make clean                     # Remove build/ and log/"

$(BUILD_DIR) $(LOG_DIR):
	@mkdir -p $@

compile: $(BUILD_DIR) $(LOG_DIR)
	@echo "# Compiling SystemVerilog files..."
	@cd $(BUILD_DIR) && $(XVLOG) -sv -d SIMULATION $(INC_DIR) $(ALL_FILES) -log $(LOG_DIR)/xvlog.log

elaborate: compile
	@echo "# Elaborating $(TOP)..."
	@cd $(BUILD_DIR) && $(XELAB) $(TOP) -s snap_$(TOP) -debug all -timescale 1ns/1ps -log $(LOG_DIR)/xelab.log

simulate: elaborate
	@echo "# Simulating $(TOP)..."
	@cd $(BUILD_DIR) && $(XSIM) snap_$(TOP) -runall -log $(LOG_DIR)/xsim.log

sim: simulate

gui: elaborate
	@echo "# Opening $(TOP) in GUI..."
	@cd $(BUILD_DIR) && $(XSIM) snap_$(TOP) -gui -log $(LOG_DIR)/xsim_gui.log

clean:
	@echo "# Cleaning build/ and log/..."
	@rm -rf $(BUILD_DIR) $(LOG_DIR)