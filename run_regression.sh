
#!/bin/bash

# Stop on unset variables and pipeline errors.
set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR"

PASSED=0
FAILED=0

# Preserve the original instruction memory program.
ORIGINAL_PROGRAM=$(mktemp)
cp program.hex "$ORIGINAL_PROGRAM"

restore_program() {
    cp "$ORIGINAL_PROGRAM" program.hex
    rm -f "$ORIGINAL_PROGRAM"
}

trap restore_program EXIT

# Collect all RTL source files.
mapfile -t RTL_FILES < <(find rtl -name '*.v' -print | sort)

# Run one testbench.
run_test() {
    local name="$1"
    local top="$2"
    local program="$3"
    local testbench="$4"
    local expected="$5"

    echo ""
    echo "=================================================="
    echo "TEST: $name"
    echo "=================================================="

    # Select the program required by this test.
    if [[ "$program" != "-" ]]; then
        if [[ ! -f "$program" ]]; then
            echo "FAIL: Program file not found: $program"
            FAILED=$((FAILED + 1))
            return
        fi
        cp "$program" program.hex
    fi

    # Check testbench existence.
    if [[ ! -f "$testbench" ]]; then
        echo "FAIL: Testbench not found: $testbench"
        FAILED=$((FAILED + 1))
        return
    fi

    # Clean previous build.
    rm -rf obj_dir

    # Compile.
    if ! verilator --binary --timing -Wall -Wno-fatal \
        --top-module "$top" \
        "${RTL_FILES[@]}" \
        "$testbench"; then

        echo "FAIL: Compilation failed - $name"
        FAILED=$((FAILED + 1))
        return
    fi

    # Simulate.
    local log_file="/tmp/${top}_regression.log"

    if ! ./obj_dir/"V${top}" 2>&1 | tee "$log_file"; then
        echo "FAIL: Simulation failed - $name"
        FAILED=$((FAILED + 1))
        return
    fi

    # Reject explicit failure and timeout messages.
    if grep -Eiq \
    '^[[:space:]]*(FAIL:|TEST FAILED:|SOME TESTS FAILED!|FORWARDING TESTS FAILED:|TIMEOUT:|TEST FAILURES DETECTED)' \
        "$log_file"; then

        echo "FAIL: Failure message detected - $name"
        FAILED=$((FAILED + 1))
        return
    fi

    # Require the expected success message.
    if ! grep -Fq "$expected" "$log_file"; then
        echo "FAIL: Expected success message not found - $name"
        FAILED=$((FAILED + 1))
        return
    fi

    echo "PASS: $name"
    PASSED=$((PASSED + 1))
}

# ==================================================
# UNIT TESTS (6)
# ==================================================

run_test "ALU" \
    tb_alu - tb/unit/tb_alu.v \
    "ALL ALU TESTS PASSED!"

run_test "Control Unit" \
    tb_control_unit - tb/unit/tb_control_unit.v \
    "ALL TESTS PASSED!"

run_test "Forwarding Unit" \
    tb_forwarding_unit - tb/unit/tb_forwarding_unit.v \
    "ALL 7 FORWARDING TESTS PASSED!"

run_test "Hazard Detection Unit" \
    tb_hazard_detection_unit - tb/unit/tb_hazard_detection_unit.v \
    "ALL HAZARD DETECTION TESTS PASSED"

run_test "Immediate Generator" \
    tb_immediate_generator - tb/unit/tb_immediate_generator.v \
    "ALL IMMEDIATE GENERATOR TESTS PASSED"

run_test "Register File" \
    tb_register_file - tb/unit/tb_register_file.v \
    "ALL REGISTER FILE TESTS PASSED!"

# ==================================================
# STANDALONE MODULE TESTS (10)
# ==================================================

run_test "Data Memory" \
    tb_data_memory - tb/tb_data_memory.v \
    "ALL 11 DATA MEMORY TESTS PASSED"

run_test "Execute Stage" \
    tb_execute_stage - tb/tb_execute_stage.v \
    "ALL TESTS PASSED"

run_test "EX/MEM Register" \
    tb_ex_mem_register - tb/tb_ex_mem_register.v \
    "ALL EX/MEM REGISTER TESTS PASSED"

run_test "ID/EX Register" \
    tb_id_ex_register - tb/tb_id_ex_register.v \
    "ALL ID/EX REGISTER TESTS PASSED!"

run_test "IF/ID Register" \
    tb_if_id_register - tb/tb_if_id_register.v \
    "ALL TESTS PASSED!"

run_test "Instruction Fetch" \
    tb_instruction_fetch tb/programs/instruction_fetch.hex \
    tb/tb_instruction_fetch.v \
    "ALL TESTS PASSED!"

run_test "Memory Stage" \
    tb_memory_stage - tb/tb_memory_stage.v \
    "ALL MEMORY STAGE TESTS PASSED"

run_test "MEM/WB Register" \
    tb_mem_wb_register - tb/tb_mem_wb_register.v \
    "ALL MEM/WB REGISTER TESTS PASSED"

run_test "Top-Level RISC-V Processor" \
    tb_riscv_processor tb/programs/jal.hex \
    tb/tb_riscv_processor.v \
    "ALL JAL FLUSH TESTS PASSED!"

run_test "Writeback Stage" \
    tb_write_back_stage - tb/tb_write_back_stage.v \
    "ALL WB STAGE TESTS PASSED"

# ==================================================
# INTEGRATION TESTS (15)
# ==================================================

run_test "BNE Forwarding" \
    tb_bne_forwarding tb/programs/bne_forwarding.hex \
    tb/integration/tb_bne_forwarding.v \
    "ALL BNE FORWARDING TESTS PASSED!"

run_test "Branch Flush" \
    tb_branch_flush tb/programs/branch.hex \
    tb/integration/tb_branch_flush.v \
    "ALL BRANCH FLUSH TESTS PASSED!"

run_test "Branch Forwarding" \
    tb_branch_forwarding tb/programs/branch_forwarding.hex \
    tb/integration/tb_branch_forwarding.v \
    "ALL BRANCH FORWARDING TESTS PASSED!"

run_test "Branch Not Taken" \
    tb_branch_not_taken tb/programs/branch_not_taken.hex \
    tb/integration/tb_branch_not_taken.v \
    "ALL BRANCH NOT TAKEN TESTS PASSED!"

run_test "Consecutive Dependencies" \
    tb_consecutive_dependencies tb/programs/consecutive_dependencies.hex \
    tb/integration/tb_consecutive_dependencies.v \
    "ALL CONSECUTIVE DEPENDENCY TESTS PASSED!"

run_test "Forwarding Priority" \
    tb_forwarding_priority tb/programs/forwarding_priority.hex \
    tb/integration/tb_forwarding_priority.v \
    "ALL FORWARDING PRIORITY TESTS PASSED!"

run_test "JAL Flush" \
    tb_jal_flush tb/programs/jal.hex \
    tb/integration/tb_jal_flush.v \
    "ALL JAL FLUSH TESTS PASSED!"

run_test "Load-Store Dependency" \
    tb_load_store_dependency tb/programs/load_store_dependency.hex \
    tb/integration/tb_load_store_dependency.v \
    "ALL LOAD-TO-STORE TESTS PASSED!"

run_test "Load-to-Store" \
    tb_load_to_store tb/programs/load_to_store.hex \
    tb/integration/tb_load_to_store.v \
    "ALL LOAD-TO-STORE TESTS PASSED!"

run_test "Load-Use Forwarding" \
    tb_load_use_forwarding tb/programs/load_use_forwarding.hex \
    tb/integration/tb_load_use_forwarding.v \
    "ALL LOAD-USE FORWARDING TESTS PASSED!"

run_test "Load-Use Stall" \
    tb_load_use_stall tb/programs/load_use.hex \
    tb/integration/tb_load_use_stall.v \
    "ALL LOAD-USE TESTS PASSED!"

run_test "Reset Verification" \
    tb_reset tb/programs/reset_test.hex \
    tb/integration/tb_reset.v \
    "ALL RESET TESTS PASSED!"

run_test "Store Forwarding" \
    tb_store_forwarding tb/programs/store_forwarding.hex \
    tb/integration/tb_store_forwarding.v \
    "ALL STORE FORWARDING TESTS PASSED!"

run_test "Store-Load Integration" \
    tb_store_load tb/programs/store_load.hex \
    tb/integration/tb_store_load.v \
    "ALL SW/LW TESTS PASSED!"

run_test "Supported Instructions" \
    tb_supported_instructions tb/programs/supported_instructions.hex \
    tb/integration/tb_supported_instructions.v \
    "ALL SUPPORTED INSTRUCTION TESTS PASSED!"

# ==================================================
# FINAL SUMMARY
# ==================================================

echo ""
echo "=================================================="
echo "             REGRESSION SUMMARY"
echo "=================================================="
echo "Total tests : $((PASSED + FAILED))"
echo "Passed      : $PASSED"
echo "Failed      : $FAILED"
echo "=================================================="

if [[ "$FAILED" -eq 0 ]]; then
    echo "ALL REGRESSION TESTS PASSED!"
else
    echo "REGRESSION FAILED. Check the test output above."
    exit 1
fi
