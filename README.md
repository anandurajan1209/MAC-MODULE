# FPGA matrix multiplier

Enter two square matrices using four switches and a button. The FPGA displays each element of their product in decimal. The size can change between runs without rebuilding the bitstream.

## Try a 2×2 multiplication

1. Press Reset (PB_SW1). Set `sw[3:0]` to `0010` and press Next (PB_SW0).
2. Enter matrix A in row order. Set the switches to each of **1, 2, 3, 4** and press Next after every value.
3. Enter matrix B the same way using **5, 6, 7, 8**.
4. At `CAL`, press Next to display `C00`. Continue pressing Next to cycle through the results.

| Position | Calculation | Decimal result |
| --- | --- | ---: |
| C00 | 1 × 5 + 2 × 7 | 19 |
| C01 | 1 × 6 + 2 × 8 | 22 |
| C10 | 3 × 5 + 4 × 7 | 43 |
| C11 | 3 × 6 + 4 × 8 | 50 |

The display wraps to C00. Reset starts a new problem. The size selector clamps values below 2 to 2 and above 4 to 4. Matrix entries are unsigned integers from 0 to 15.

## How the datapath works

The input controller stores A and B in zero-filled 4×4 arrays with a row stride of four. The computation runs continuously. One register stage captures 64 products and the next sums groups of four into 16 outputs. A smaller matrix uses the same hardware with unused entries held at zero.

Each product fits in 8 bits. The maximum dot product is 4 × 15 × 15 = **900**, which fits the three decimal digits and the 12-bit result bus.

## Verify the design

Run with Verilator 5 and a C++ build toolchain.

```sh
verilator --binary --timing --top-module tb_matrix verilog_code.v tb_matrix.sv
./obj_dir/Vtb_matrix
```

[tb_matrix.sv](tb_matrix.sv) drives the switches and buttons with a shorter debounce interval. It compares each selected result with a reference dot product for sizes 2, 3 and 4. It also checks reset, a button glitch, maximum inputs and output wraparound. Look for `PASS: matrix`.

## Vivado setup

Use [verilog_code.v](verilog_code.v) with `top_matrix_gpu_system` as the synthesis top. [constraint.xdc](constraint.xdc) assumes a 100 MHz clock and two active-low display banks. Verify the pin map and I/O voltages against the target board before programming. Add the testbench only to simulation sources.
