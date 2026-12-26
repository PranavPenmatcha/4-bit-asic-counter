
`default_nettype none

module tt_um_pranavpenmatcha_counter (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

    wire [3:0] q;

    // instantiate counter
    counter u_counter (
        .clk(clk),
        .rst_n(rst_n),
        .q(q)
    );


  // All output pins must be assigned. If not used, assign to 0.
  assign uo_out[3:0] = q;
  assign uo_out[7:4] = 4'b0;
  assign uio_out = 8'b0;
  assign uio_oe  = 8'b0;

  // List all unused inputs to prevent warnings
  wire _unused = &{ena, clk, rst_n, 1'b0};

endmodule
