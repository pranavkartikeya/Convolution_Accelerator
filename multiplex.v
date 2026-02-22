module multiplex #(parameter size=2, input_size=4, kernel_size=3, output_size=2, K=2)(
    input wire clk,
    input wire rst,
    input wire row_shift,
    input wire input_k_a,
    input wire [input_size*(input_size/2+1)*size-1:0] in,
    output reg [size-1:0] out
);

   



    parameter index_width = $clog2(input_size);
    reg [index_width-1:0] row, column;
    reg [index_width-1:0] next_row, next_column;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out <= 0;
            row <= K;
            column <= 0;
            next_row<=0;
            next_column<=0;
        end else begin
            if (input_k_a) begin
                next_row = row + row_shift;
                next_column = (row_shift) ? 0 : column ;

                // Update output using next values instead of old ones
                out <= in[(next_row * input_size + next_column+1) * size - 1 -: size];

                row <= next_row;
                column <= next_column+1;
            end
        end
    end
endmodule
