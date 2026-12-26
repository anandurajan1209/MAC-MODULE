`timescale 1ns/1ps
module tb_matrix;
    logic clk = 0, rst = 1, btn = 0;
    logic [3:0] sw;
    wire [3:0] la, ra;
    wire [6:0] ls, rs;
    top_matrix_gpu_system #(.DEBOUNCE_CYCLES(3)) dut(clk,rst,btn,sw,la,ls,ra,rs);
    always #5 clk = ~clk;

    task automatic press(input logic [3:0] value);
        sw = value;
        btn = 1;
        repeat (9) @(negedge clk);
        btn = 0;
        repeat (8) @(negedge clk);
    endtask

    task automatic check_matrix(input int n, input bit maximum);
        int a[0:15], b[0:15], expected;
        rst = 1;
        repeat (2) @(negedge clk);
        for (int i = 0; i < 16; i++)
            if (dut.C[i] !== 0) $fatal(1, "Reset C[%0d]",i);
        rst = 0;
        btn = 1;
        @(negedge clk); btn = 0;
        repeat (6) @(negedge clk);
        if (dut.state !== 0) $fatal(1, "Button glitch");
        press(n[3:0]);
        for (int i = 0; i < n*n; i++) begin
            a[i] = maximum ? 15 : (3*i+1)%16;
            b[i] = maximum ? 15 : (5*i+2)%16;
            press(a[i][3:0]);
        end
        for (int i = 0; i < n*n; i++) press(b[i][3:0]);
        if (dut.state !== 3) $fatal(1, "Missing CAL");
        press(0);
        for (int r = 0; r < n; r++)
            for (int c = 0; c < n; c++) begin
                expected = 0;
                for (int k = 0; k < n; k++)
                    expected += a[r*n+k] * b[k*n+c];
                if (dut.state !== 4 || dut.row !== r[2:0] || dut.col !== c[2:0] ||
                    int'(dut.right_val_to_convert) !== expected)
                    $fatal(1,"Size %0d C[%0d,%0d] expected %0d",n,r,c,expected);
                press(0);
            end
        if (dut.row !== 0 || dut.col !== 0) $fatal(1, "Wrap failed");
    endtask
    initial begin
        for (int n = 2; n <= 4; n++) check_matrix(n,0);
        check_matrix(4,1);
        check_matrix(2,0);
        $display("PASS: matrix");
        $finish;
    end
endmodule
