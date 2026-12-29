#!/bin/sh
set -e
xvlog -sv -i include -i submodule/adn_common/include -f files.f
xelab tb_apb3_cdc_fifo -timescale 1ns/1ps -debug typical -s apb3_sim
xsim apb3_sim -runall