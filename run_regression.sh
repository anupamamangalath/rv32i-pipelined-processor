
#!/bin/bash

# Stop if a command fails.
set -euo pipefail

# Find the project root.
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR"

# Preserve the original instruction program.
ORIGINAL_PROGRAM=$(mktemp)
cp program.hex "$ORIGINAL_PROGRAM"

# Restore the original program whenever the script exits.
restore_program() {
    cp "$ORIGINAL_PROGRAM" program.hex
    rm -f "$ORIGINAL_PROGRAM"
}

trap restore_program EXIT

# Run one integration test.
run_test() {
    local test_name="$1"
    local top_module="$2"
    local program_file="$3"
    local testbench_file="$4"

    echo ""
    echo "========================================"
    echo "Running: $test_name"
    echo "========================================"

    # Select the instruction program for this test.
    cp "$program_file" program.hex

    # Remove generated files from the previous build.
    rm -rf obj_dir

    # Compile the RTL and selected testbench.
    verilator --binary --timing -Wall -Wno-fatal \
        --top-module "$top_module" \
        $(find rtl -name '*.v' -print) \
        "$testbench_file"

    # Run simulation and save its output.
    local log_file="/tmp/${top_module}.log"
    ./obj_dir/"V${top_module}" | tee "$log_file"

    # Check that the testbench explicitly reported success.
    if ! grep -q "ALL .* TESTS PASSED" "$log_file"; then
        echo "FAIL: $test_name"
        exit 1
    fi

    echo "PASS: $test_name"
}

# =====================================================
# INTEGRATION REGRESSION TESTS
# =====================================================

run_test "Load-use hazard" \
    "tb_load_use_stall" \
    "tb/programs/load_use.hex" \
    "tb/integration/tb_load_use_stall.v"

run_test "Branch flush" \
    "tb_branch_flush" \
    "tb/programs/branch.hex" \
    "tb/integration/tb_branch_flush.v"

run_test "JAL flush" \
    "tb_jal_flush" \
    "tb/programs/jal.hex" \
    "tb/integration/tb_jal_flush.v"

run_test "SW/LW integration" \
    "tb_store_load" \
    "tb/programs/store_load.hex" \
    "tb/integration/tb_store_load.v"

run_test "Load-to-store dependency" \
    "tb_load_store_dependency" \
    "tb/programs/load_store_dependency.hex" \
    "tb/integration/tb_load_store_dependency.v"

echo ""
echo "========================================"
echo "ALL 5 INTEGRATION REGRESSION TESTS PASSED"
echo "========================================"
