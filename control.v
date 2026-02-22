module control #(parameter input_size=4, kernel_size=3, output_size=2)(
    clk, rst, start,
    idle, local_rst,
    row_shift, input_k_a,
    mul
    );


    input clk, rst,start;

    output reg idle, local_rst; // 1 if the module is idle, 0 if it is busy
    output reg row_shift, input_k_a; // row_shift is 1 if the row is shifted, 0 otherwise
    output reg mul; // 1 if the multiplication is enabled, 0 otherwise

    reg count_start, count_rst;           //control signals for the counter
    reg [$clog2(output_size+kernel_size):0] count;          //count output



  reg [0:3] state;
  parameter S0 = 4'b0001,           //initialising  multiplexer and fetch kernel
            S1 = 4'b0010,           //start the computing
            S2 = 4'b0011;           //waiting for the computing to finish



    //counter setting

    always @(posedge clk) begin
        if(count_rst) begin
            count <= 4'b0000;
        end
        else if(count_start) begin
            count <= count + 1;
        end
        else begin
            count <= count;
        end
    end


  always @(posedge clk, posedge rst) 
  begin
    if (rst) 
    begin
        input_k_a <= 1'b0;
        row_shift <= 0;
        mul <= 1'b0;
        local_rst <= 1'b1;
        idle=1'b1;
        count_rst<=1;
        count_start<=0;
        state <= S0;
    end
    else 
    begin
      case(state) 
        S0 :                //initialising if start is HIGH reg_bank, multiplexer and fetch kernel
        begin 
            input_k_a <= 1'b0;
            row_shift <= 0;
            mul <= 1'b0;
            local_rst <= 1'b1;
            count_rst<=1;
            count_start<=0;
            if(start) begin             //go to next state: starting the computing
                idle <= 1'b0;
                state <= S1;
            end
            else begin                     //remain in the same state:initilisation
                idle <= 1'b1;
                state <= S0;
            end
        end
        S1 :                                //start the computing and wait
        begin
            input_k_a <= 1'b1;
            count_rst<=0;
            local_rst<=0;
            if(count==((output_size+kernel_size-1)*output_size)/2) begin     //finish   
                state <= S2;
                count_start<=0;
                mul<=0;
                row_shift<=0;
            end
            else if((count%(output_size+kernel_size-1))<kernel_size-1) begin       //shifting the initial inputs: multiplication is disabled
                mul <= 1'b0;
                state <= S1;
                row_shift<=0;
                count_start<=1;
            end
            else if((count%(output_size+kernel_size-1))==output_size+kernel_size-2)begin               //row ending
                row_shift=1;
                mul <= 1'b1;
                state <= S1;
                count_start<=1;
            end
            else begin
                row_shift=0;
                mul=1;
                state <= S1;
                count_start<=1;
            end
            

        end

        S2 :                        //finish and waiting for new start
        begin
          row_shift <= 0;
          mul <= 1'b0;
          if(start) begin
            state <= S0;
          end
          else begin
            state <= S2;
          end
        end

        default : 
        begin
          state <= S0;
        end
      endcase
    end
  end
endmodule



/*
-------------------------------------------------------------
// Testbench for control module
-------------------------------------------------------------
module tb();
    // Clock, reset, and start signals for driving the DUT
    reg clk, rst, start;
    // Output wires to observe DUT behavior
    wire idle, local_rst, row_shift, input_k_a, mul;

    // Instantiate the control module (Device Under Test)
    control #(
        .input_size(3),    // Set input size parameter
        .output_size(2),   // Set output size parameter
        .kernel_size(3)    // Set kernel size parameter
    ) control_inst (
        .clk(clk),             // Connect clock
        .rst(rst),             // Connect reset
        .start(start),         // Connect start
        .idle(idle),           // Observe idle output
        .local_rst(local_rst), // Observe local reset
        .row_shift(row_shift), // Observe row shift
        .input_k_a(input_k_a), // Observe input_k_a
        .mul(mul)              // Observe multiplication enable
    );

    // Clock generation: toggles clk every 5 time units (10ns period)
    always #5 clk = ~clk;

    // Test sequence: applies reset and start pulses, then ends simulation
    initial begin
        $dumpfile("control.vcd");      // VCD file for waveform viewing
        $dumpvars(0, control_inst);     // Dump all signals in DUT
        clk   = 0;                      // Initialize clock
        rst   = 0;                      // Initialize reset
        start = 0;                      // Initialize start
        #10 rst   = 1;                  // Assert reset
        #10 rst   = 0;                  // Deassert reset
        #10 start = 1;                  // Assert start
        #10 start = 0;                  // Deassert start
        #100 $finish;                   // End simulation after 100 time units
    end
endmodule
*/