`timescale 1ns/1ns
`include "mac.v"
`include "control.v"
`include "multiplex.v"

module convolution (
    clk, rst, start,
    idle, result_1, result_2
);

    parameter input_size  = 4,
              kernel_size = 3,
              output_size = input_size - kernel_size + 1,
              size        = 8;

    input  wire clk, rst, start;
    output wire idle;
    output wire [size-1:0] result_1, result_2;

    // Declaring all internal signals
    wire local_rst, row_shift, input_k_a, mul;
    wire [input_size*input_size*size-1:0] in;
    wire [kernel_size*kernel_size*size-1:0] out_arr_1, out_arr_2;
    
    wire [size-1:0] in_arr_1[kernel_size*kernel_size-1:0];
    wire [size-1:0] in_arr_2[kernel_size*kernel_size-1:0];
    wire [size-1:0] kernel[kernel_size*kernel_size-1:0];
    

    genvar i, j;
    generate
        // Initializing input array
        for (i = 1; i <= input_size*input_size; i = i + 1) begin
            assign in[i*size-1 -: size] = i;
        end
        
        // Initializing kernel array
        for (i = 0; i < kernel_size*kernel_size; i = i + 1) begin
            assign kernel[i] = i + 1;
        end
        // Alternative kernel values (commented out):
        // assign kernel[0] = -1;
        // assign kernel[1] = 0;
        // assign kernel[2] = 1;
        // assign kernel[3] = -2;
        // assign kernel[4] = 0;
        // assign kernel[5] = 2;
        // assign kernel[6] = -1;
        // assign kernel[7] = 0;
        // assign kernel[8] = 1;

        // Initializing multiplexers and MAC units for first array
        for (i = 0; i < kernel_size; i = i + 1) begin
            // Multiplexer at the end of every row
            multiplex #(
                .size(size),
                .input_size(input_size),
                .kernel_size(kernel_size),
                .output_size(output_size),
                .K(i)
            ) mux (
                .clk(clk),
                .rst(local_rst),
                .row_shift(row_shift),
                .input_k_a(input_k_a),
                .in(in[input_size*(input_size/2+1)*size - 1 : 0]),
                .out(in_arr_1[(i+1)*kernel_size-1])
            );
            
            for (j = 0; j < kernel_size; j = j + 1) begin
                if (j == 0) begin // Starting of the row MAC unit
                    mac #(.N(size)) mac_inst (
                        .clk(clk),
                        .rst(local_rst),
                        .mul(mul),
                        .data_in(in_arr_1[i*kernel_size]),
                        .kernel(kernel[i*kernel_size]),
                        .out(out_arr_1[(i*kernel_size+j+1)*size-1 -: size])
                    );
                end
                else if (j == kernel_size-1) begin // End of row MAC unit's input is output of multiplexer
                    mac_shift #(.N(size)) mac_shift_inst (
                        .clk(clk),
                        .rst(local_rst),
                        .mul(mul),
                        .data_in(in_arr_1[(i+1)*kernel_size-1]),
                        .kernel(kernel[(i+1)*kernel_size-1]),
                        .out(out_arr_1[(i+1)*kernel_size*size-1 -: size]),
                        .shift_out(in_arr_1[(i+1)*kernel_size-2])
                    );
                end
                else begin
                    mac_shift #(.N(size)) mac_shift_inst (
                        .clk(clk),
                        .rst(local_rst),
                        .mul(mul),
                        .data_in(in_arr_1[i*kernel_size+j]),
                        .kernel(kernel[i*kernel_size+j]),
                        .out(out_arr_1[(i*kernel_size+j+1)*size-1 -: size]),
                        .shift_out(in_arr_1[i*kernel_size+j-1])
                    );
                end
            end
        end

        // Initializing multiplexers and MAC units for second array
        for (i = 0; i < kernel_size; i = i + 1) begin
            // Multiplexer at the end of every row
            multiplex #(
                .size(size),
                .input_size(input_size),
                .kernel_size(kernel_size),
                .output_size(output_size),
                .K(i)
            ) mux (
                .clk(clk),
                .rst(local_rst),
                .row_shift(row_shift),
                .input_k_a(input_k_a),
                .in(in[input_size*input_size*size - 1 -: input_size*(input_size/2+1)*size]),
                .out(in_arr_2[(i+1)*kernel_size-1])
            );
            
            for (j = 0; j < kernel_size; j = j + 1) begin
                if (j == 0) begin // Starting of the row MAC unit
                    mac #(.N(size)) mac_inst (
                        .clk(clk),
                        .rst(local_rst),
                        .mul(mul),
                        .data_in(in_arr_2[i*kernel_size]),
                        .kernel(kernel[i*kernel_size]),
                        .out(out_arr_2[(i*kernel_size+j+1)*size-1 -: size])
                    );
                end
                else if (j == kernel_size-1) begin // End of row MAC unit's input is output of multiplexer
                    mac_shift #(.N(size)) mac_shift_inst (
                        .clk(clk),
                        .rst(local_rst),
                        .mul(mul),
                        .data_in(in_arr_2[(i+1)*kernel_size-1]),
                        .kernel(kernel[(i+1)*kernel_size-1]),
                        .out(out_arr_2[(i+1)*kernel_size*size-1 -: size]),
                        .shift_out(in_arr_2[(i+1)*kernel_size-2])
                    );
                end
                else begin
                    mac_shift #(.N(size)) mac_shift_inst (
                        .clk(clk),
                        .rst(local_rst),
                        .mul(mul),
                        .data_in(in_arr_2[i*kernel_size+j]),
                        .kernel(kernel[i*kernel_size+j]),
                        .out(out_arr_2[(i*kernel_size+j+1)*size-1 -: size]),
                        .shift_out(in_arr_2[i*kernel_size+j-1])
                    );
                end
            end
        end
    endgenerate

    // Adder instances
    adder #(.size(size), .N(kernel_size*kernel_size)) adder_inst_1 (
        .in(out_arr_1),
        .out(result_1)
    );

    adder #(.size(size), .N(kernel_size*kernel_size)) adder_inst_2 (
        .in(out_arr_2),
        .out(result_2)
    );

    // Control unit
    control #(
        .input_size(input_size),
        .output_size(output_size),
        .kernel_size(kernel_size)
    ) ctrl (
        .clk(clk),
        .rst(rst),
        .start(start),
        .idle(idle),
        .local_rst(local_rst),
        .row_shift(row_shift),
        .input_k_a(input_k_a),
        .mul(mul)
    );

endmodule


// // Testbench module
// module tb();
//     reg clk, rst, start;
//     wire idle;
//     wire [size-1:0] result_1, result_2;

//     parameter input_size  = 8,
//               kernel_size = 3,
//               output_size = input_size - kernel_size + 1,
//               size        = 16;

//     convolution #(
//         .size(size),
//         .input_size(input_size),
//         .kernel_size(kernel_size)
//     ) conv (
//         .clk(clk),
//         .rst(rst),
//         .start(start),
//         .idle(idle),
//         .result_1(result_1),
//         .result_2(result_2)
//     );

//     always #5 clk = ~clk;

//     initial begin
//         $dumpfile("out.vcd");
//         $dumpvars(0, conv);
//         clk   = 0;
//         rst   = 0;
//         start = 0;
//         #10 rst   = 1;
//         #10 rst   = 0;
//         #10 start = 1;
//         #10 start = 0;
//         #500 $finish;
//     end
// endmodule