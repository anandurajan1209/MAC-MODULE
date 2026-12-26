`timescale 1ns / 1ps

module top_matrix_gpu_system #(
    parameter [19:0] DEBOUNCE_CYCLES = 20'd1_000_000
) (
    input clk,            // 100 MHz System Clock
    input rst_btn,        // Reset button (PB_SW1)
    input next_btn,       // Next/Save button (PB_SW0)
    input [3:0] sw,       // 4-bit input switches
    
    output reg [3:0] seg_left_an,
    output reg [6:0] seg_left_seg,
    output reg [3:0] seg_right_an,
    output reg [6:0] seg_right_seg
);

    // --- 1. ROBUST BUTTON DEBOUNCER ---
    (* ASYNC_REG = "TRUE" *) reg [1:0] next_sync;
    reg [19:0] d_cnt;
    reg next_clean, next_press;
    always @(posedge clk) begin
        if (rst_btn) begin
            next_sync <= 0;
            d_cnt <= 0;
            next_clean <= 0;
            next_press <= 0;
        end else begin
            next_sync <= {next_sync[0], next_btn};
            next_press <= 0;
            if (next_sync[1] == next_clean) begin
                d_cnt <= 0;
            end else if (d_cnt == DEBOUNCE_CYCLES - 1'b1) begin
                next_clean <= next_sync[1];
                next_press <= next_sync[1];
                d_cnt <= 0;
            end else begin
                d_cnt <= d_cnt + 1'b1;
            end
        end
    end

    // --- 2. GPU MEMORY REGISTERS (Flattened 1D Arrays) ---
    reg [3:0] A [0:15];
    reg [3:0] B [0:15];
    wire [11:0] C [0:15]; // Holds max 900
    
    parameter S_INIT = 0, S_INA = 1, S_INB = 2, S_CALC = 3, S_OUT = 4;
    reg [2:0] state;
    reg [2:0] mat_size; // Holds 2, 3, or 4
    reg [2:0] row, col;
    integer i;

    // --- 3. STATE MACHINE ---
    always @(posedge clk) begin
        if (rst_btn) begin 
            state <= S_INIT;
            row <= 0; col <= 0; mat_size <= 2;
            for(i=0; i<16; i=i+1) begin A[i] <= 0; B[i] <= 0; end
        end else if (next_press) begin
            case(state)
                S_INIT: begin
                    // Lock size between 2x2 and 4x4
                    if (sw < 2) mat_size <= 2;
                    else if (sw > 4) mat_size <= 4;
                    else mat_size <= sw[2:0];
                    
                    state <= S_INA; row <= 0; col <= 0;
                    for(i=0; i<16; i=i+1) begin A[i] <= 0; B[i] <= 0; end // Clear memory
                end
                
                S_INA: begin
                    A[(row * 4) + col] <= sw; // Save to memory
                    if (col == mat_size - 1) begin
                        col <= 0;
                        if (row == mat_size - 1) begin row <= 0; state <= S_INB; end
                        else row <= row + 1;
                    end else col <= col + 1;
                end
                
                S_INB: begin
                    B[(row * 4) + col] <= sw;
                    if (col == mat_size - 1) begin
                        col <= 0;
                        if (row == mat_size - 1) begin row <= 0; state <= S_CALC; end
                        else row <= row + 1;
                    end else col <= col + 1;
                end
                
                S_CALC: begin
                    // The GPU calculates continuously. This state just flashes "CAL" 
                    // Wait for human to press 'Next' to view answers.
                    state <= S_OUT; row <= 0; col <= 0;
                end
                
                S_OUT: begin
                    if (col == mat_size - 1) begin
                        col <= 0;
                        if (row == mat_size - 1) begin row <= 0; end // Loop answers forever
                        else row <= row + 1;
                    end else col <= col + 1;
                end
            endcase
        end
    end

    // --- 4. UNIVERSAL 4x4 PIPELINED GPU CORE ---
    matrix_max4x4_gpu my_gpu_core (
        .clk(clk), .reset(rst_btn),
        .A0(A[0]), .A1(A[1]), .A2(A[2]), .A3(A[3]), .A4(A[4]), .A5(A[5]), .A6(A[6]), .A7(A[7]),
        .A8(A[8]), .A9(A[9]), .A10(A[10]), .A11(A[11]), .A12(A[12]), .A13(A[13]), .A14(A[14]), .A15(A[15]),
        .B0(B[0]), .B1(B[1]), .B2(B[2]), .B3(B[3]), .B4(B[4]), .B5(B[5]), .B6(B[6]), .B7(B[7]),
        .B8(B[8]), .B9(B[9]), .B10(B[10]), .B11(B[11]), .B12(B[12]), .B13(B[13]), .B14(B[14]), .B15(B[15]),
        .C0(C[0]), .C1(C[1]), .C2(C[2]), .C3(C[3]), .C4(C[4]), .C5(C[5]), .C6(C[6]), .C7(C[7]),
        .C8(C[8]), .C9(C[9]), .C10(C[10]), .C11(C[11]), .C12(C[12]), .C13(C[13]), .C14(C[14]), .C15(C[15])
    );

    // --- 5. DYNAMIC DISPLAY CONTROLLER ---
    reg [16:0] refresh_counter;
    wire [1:0] active_digit;
    always @(posedge clk) refresh_counter <= rst_btn ? 17'd0 : refresh_counter + 1'b1;
    assign active_digit = refresh_counter[16:15]; 

    reg [3:0] left_char, left_row, left_col;
    reg [11:0] right_val_to_convert;
    wire [3:0] bcd_hundreds, bcd_tens, bcd_ones;

  always @(*) begin
        case(state)
            // CHANGED 4'ht to 4'hd for "t"
            S_INIT: begin left_char = 4'h5; left_row = 4'hE; left_col = 4'hd; right_val_to_convert = {8'b0, sw}; end // "SEt"
            S_INA:  begin left_char = 4'hA; left_row = {1'b0, row}; left_col = {1'b0, col}; right_val_to_convert = {8'b0, sw}; end
            S_INB:  begin left_char = 4'hb; left_row = {1'b0, row}; left_col = {1'b0, col}; right_val_to_convert = {8'b0, sw}; end
            // CHANGED 4'hL to 4'hf for "L"
            S_CALC: begin left_char = 4'hC; left_row = 4'hA; left_col = 4'hf; right_val_to_convert = 0; end // "CAL"
            S_OUT:  begin left_char = 4'hC; left_row = {1'b0, row}; left_col = {1'b0, col}; right_val_to_convert = C[(row*4)+col]; end
            default:begin left_char = 4'h0; left_row = 4'h0; left_col = 4'h0; right_val_to_convert = 0; end
        endcase
    end

    // --- 6. DECIMAL (BCD) CONVERTER ---
    // The largest possible result is 900. Each digit fits in four bits.
    wire [11:0] hundreds = right_val_to_convert / 12'd100;
    wire [11:0] tens = (right_val_to_convert % 12'd100) / 12'd10;
    wire [11:0] ones = right_val_to_convert % 12'd10;
    assign bcd_hundreds = hundreds[3:0];
    assign bcd_tens = tens[3:0];
    assign bcd_ones = ones[3:0];

    // --- 7. 7-SEGMENT HARDWARE DECODERS ---
    always @(*) begin
        seg_left_an = 4'b1111; seg_left_seg = 7'b1111111; 
        case(active_digit)
            2'b00: begin seg_left_an = 4'b0111; seg_left_seg = get_seg(left_char); end 
            2'b01: begin seg_left_an = 4'b1011; seg_left_seg = get_seg(left_row);  end 
            2'b10: begin seg_left_an = 4'b1101; seg_left_seg = get_seg(left_col);  end 
            default: begin end // Blank digit
        endcase
    end

    always @(*) begin
        seg_right_an = 4'b1111; seg_right_seg = 7'b1111111; 
        case(active_digit)
            2'b01: begin seg_right_an = 4'b1011; seg_right_seg = get_seg(bcd_hundreds); end 
            2'b10: begin seg_right_an = 4'b1101; seg_right_seg = get_seg(bcd_tens);     end 
            2'b11: begin seg_right_an = 4'b1110; seg_right_seg = get_seg(bcd_ones);     end 
            default: begin end // Blank digit
        endcase
    end

  function [6:0] get_seg;
        input [3:0] hex;
        begin
            case(hex)
                4'h0: get_seg = 7'b1000000; 4'h1: get_seg = 7'b1111001; 4'h2: get_seg = 7'b0100100; 
                4'h3: get_seg = 7'b0110000; 4'h4: get_seg = 7'b0011001; 4'h5: get_seg = 7'b0010010; // '5' or 'S'
                4'h6: get_seg = 7'b0000010; 4'h7: get_seg = 7'b1111000; 4'h8: get_seg = 7'b0000000; 
                4'h9: get_seg = 7'b0010000; 4'hA: get_seg = 7'b0001000; // A
                4'hb: get_seg = 7'b0000011; // b
                4'hC: get_seg = 7'b1000110; // C
                4'hE: get_seg = 7'b0000110; // E
                4'hd: get_seg = 7'b0000111; // t (Changed from 4'ht)
                4'hf: get_seg = 7'b1000111; // L (Changed from 4'hL)
                default: get_seg = 7'b1111111;
            endcase
        end
    endfunction
endmodule


// ========================================================================
// SUB-MODULE: Universal 4x4 parallel product and sum pipeline
// ========================================================================
module matrix_max4x4_gpu(
    input clk, reset,
    input [3:0] A0, A1, A2, A3, A4, A5, A6, A7, A8, A9, A10, A11, A12, A13, A14, A15,
    input [3:0] B0, B1, B2, B3, B4, B5, B6, B7, B8, B9, B10, B11, B12, B13, B14, B15,
    output reg [11:0] C0, C1, C2, C3, C4, C5, C6, C7, C8, C9, C10, C11, C12, C13, C14, C15
);
    // STAGE 1: 64 Parallel DSP Multipliers
    function [11:0] sum4;
        input [7:0] a, b, c, d;
        begin
            sum4 = {4'b0,a} + {4'b0,b} + {4'b0,c} + {4'b0,d};
        end
    endfunction

    integer k;
    reg [7:0] P [0:63];
    always @(posedge clk) begin
        if (reset) begin
            for (k = 0; k < 64; k = k + 1) P[k] <= 0;
        end else begin
            // Row 0
            P[0] <=A0*B0;  P[1] <=A1*B4;  P[2] <=A2*B8;  P[3] <=A3*B12; // C00
            P[4] <=A0*B1;  P[5] <=A1*B5;  P[6] <=A2*B9;  P[7] <=A3*B13; // C01
            P[8] <=A0*B2;  P[9] <=A1*B6;  P[10]<=A2*B10; P[11]<=A3*B14; // C02
            P[12]<=A0*B3;  P[13]<=A1*B7;  P[14]<=A2*B11; P[15]<=A3*B15; // C03
            // Row 1
            P[16]<=A4*B0;  P[17]<=A5*B4;  P[18]<=A6*B8;  P[19]<=A7*B12; // C10
            P[20]<=A4*B1;  P[21]<=A5*B5;  P[22]<=A6*B9;  P[23]<=A7*B13; // C11
            P[24]<=A4*B2;  P[25]<=A5*B6;  P[26]<=A6*B10; P[27]<=A7*B14; // C12
            P[28]<=A4*B3;  P[29]<=A5*B7;  P[30]<=A6*B11; P[31]<=A7*B15; // C13
            // Row 2
            P[32]<=A8*B0;  P[33]<=A9*B4;  P[34]<=A10*B8; P[35]<=A11*B12; // C20
            P[36]<=A8*B1;  P[37]<=A9*B5;  P[38]<=A10*B9; P[39]<=A11*B13; // C21
            P[40]<=A8*B2;  P[41]<=A9*B6;  P[42]<=A10*B10;P[43]<=A11*B14; // C22
            P[44]<=A8*B3;  P[45]<=A9*B7;  P[46]<=A10*B11;P[47]<=A11*B15; // C23
            // Row 3
            P[48]<=A12*B0; P[49]<=A13*B4; P[50]<=A14*B8; P[51]<=A15*B12; // C30
            P[52]<=A12*B1; P[53]<=A13*B5; P[54]<=A14*B9; P[55]<=A15*B13; // C31
            P[56]<=A12*B2; P[57]<=A13*B6; P[58]<=A14*B10;P[59]<=A15*B14; // C32
            P[60]<=A12*B3; P[61]<=A13*B7; P[62]<=A14*B11;P[63]<=A15*B15; // C33
        end
    end

    // STAGE 2: 16 Parallel Adders
    always @(posedge clk) begin
        if (reset) begin
            C0 <= 0; C1 <= 0; C2 <= 0; C3 <= 0;
            C4 <= 0; C5 <= 0; C6 <= 0; C7 <= 0;
            C8 <= 0; C9 <= 0; C10 <= 0; C11 <= 0;
            C12 <= 0; C13 <= 0; C14 <= 0; C15 <= 0;
        end else begin
            C0 <= sum4(P[0], P[1], P[2], P[3]);
            C1 <= sum4(P[4], P[5], P[6], P[7]);
            C2 <= sum4(P[8], P[9], P[10], P[11]);
            C3 <= sum4(P[12], P[13], P[14], P[15]);
            
            C4 <= sum4(P[16], P[17], P[18], P[19]);
            C5 <= sum4(P[20], P[21], P[22], P[23]);
            C6 <= sum4(P[24], P[25], P[26], P[27]);
            C7 <= sum4(P[28], P[29], P[30], P[31]);
            
            C8 <= sum4(P[32], P[33], P[34], P[35]);
            C9 <= sum4(P[36], P[37], P[38], P[39]);
            C10<= sum4(P[40], P[41], P[42], P[43]);
            C11<= sum4(P[44], P[45], P[46], P[47]);
            
            C12<= sum4(P[48], P[49], P[50], P[51]);
            C13<= sum4(P[52], P[53], P[54], P[55]);
            C14<= sum4(P[56], P[57], P[58], P[59]);
            C15<= sum4(P[60], P[61], P[62], P[63]);
        end
    end
endmodule
