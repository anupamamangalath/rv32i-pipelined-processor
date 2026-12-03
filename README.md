# RV32I Five-Stage Pipelined Processor

## Overview
Design and implementation of a 32-bit pipelined RISC-V
processor using Verilog.

## Architecture
Five-stage pipeline:
1. Instruction Fetch (IF)
2. Instruction Decode (ID)
3. Execute (EX)
4. Memory Access (MEM)
5. Write Back (WB)

## Features
- RV32I instruction subset
- Pipeline registers
- Forwarding unit
- Hazard detection
- Stall and flush control
- Functional verification
- Synthesis using Yosys
- Physical implementation using OpenROAD

## Technology
- RTL: Verilog
- Simulation: Icarus Verilog / GTKWave
- Synthesis: Yosys
- Physical Design: OpenROAD
- PDK: SkyWater 130nm

## Project Status
Under development.

## Author
Anupama
