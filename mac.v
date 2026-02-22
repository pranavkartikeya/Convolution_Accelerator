module mac #(parameter N=32)              //does the operation of input*kernel
(
    clk, rst, mul,
    data_in,kernel,
    out
);

  input wire clk,rst,mul;         //mul HIGH means enabling the multiplication
  input wire[N-1:0] data_in,       //data width bits input port
                    kernel;        //data width bits kernel port
  output reg[N-1:0] out;                   //output port

  always @(posedge clk, posedge rst) begin
    if(rst) begin
      out<=0;                         //resetting the output at positive edge of reset
    end
    else begin
      if(mul) begin
        out<=data_in*kernel;          //multiplying the input and kernel
      end
    end
  end

endmodule

module mac_shift #(parameter N=16)(             //does the operation of input*kernel and also shifts the input data
  clk, rst, mul,
  data_in, kernel,
  out,
  shift_out
);
  input wire clk,rst,mul;          //High mul means enabling the multiplication
  input wire[N-1:0] data_in,       //data width bits input port
                    kernel;        //data width bits kernel port
  output reg[N-1:0] out;                   //output port
  output reg[N-1:0] shift_out;

  always @(posedge clk, posedge rst) begin
    if(rst) begin                       //resetting the output at positive edge of reset
	    out<=0;
	    shift_out<=0;                     //resetting the shift_out at positive edge of reset
    end
    else begin
      if(mul) begin
        out<=data_in*kernel;            //multiplying the input and kernel
      end
      shift_out<=data_in;               //shifting the input data
    end
  end

endmodule

module adder #(parameter size=4, N=9)(              //N input full adder
    in,
    out
);
    input wire[N*size-1:0] in;
    output wire[size-1:0] out;
    wire [size-1:0] temp[N-2:0];
    genvar i;
    assign temp[0]=in[size-1 -: size]+in[2*size-1 -: size];
    generate 
        for(i=3;i<N+1;i=i+1) begin
            assign temp[i-2]=temp[i-3]+in[i*size-1 -: size];
        end
    endgenerate

    assign out=temp[N-2];

endmodule


// // -------------------------------------------------------------
// // Testbench for mac_shift module
// // -------------------------------------------------------------
// module tb();
//     parameter size = 8;
//     reg clk, rst, mul;
//     reg [size-1:0] in, kernel;
//     wire [size-1:0] out, shift;
//     integer i;

//     // Instantiate the mac_shift module (Unit Under Test)
//     mac_shift #(.N(size)) mac_inst (
//         .clk(clk),
//         .rst(rst),
//         .mul(mul),
//         .data_in(in),
//         .kernel(kernel),
//         .out(out),
//         .shift_out(shift)
//     );

//     // Clock generation: 10ns period
//     always #5 clk = ~clk;

//     // Test sequence: initialize and apply stimulus
//     initial begin
//         $dumpfile("out.vcd");
//         $dumpvars(0, tb);
//         in     = 6;
//         kernel = 2;
//         clk    = 0;
//         rst    = 0;
//         mul    = 0;
//         #10 rst = 1;
//         #10 rst = 0;
//         #10 mul = 1;
//         #10;
//         $display("in     = %d", in);
//         $display("kernel = %d", kernel);
//         $display("out    = %d", out);
//         $display("shift  = %d", shift);
//         #10;
//         $finish;
//     end
// endmodule

