# RV32I Processor Architecture

## Overview
A 32-bit, five-stage pipelined RISC-V processor.

## Pipeline Stages

1. IF - Instruction Fetch
2. ID - Instruction Decode
3. EX - Execute
4. MEM - Memory Access
5. WB - Write Back

## Processor Components

- Program Counter
- Instruction Memory
- Instruction Decoder
- Register File
- Immediate Generator
- ALU
- Data Memory
- Control Unit
- Forwarding Unit
- Hazard Detection Unit
- Pipeline Registers

## Register File
- 32 registers
- 32 bits per register
- Two read ports
- One write port
- x0 hardwired to zero

## Initial Instruction Subset
Refer to instruction_support.md.
