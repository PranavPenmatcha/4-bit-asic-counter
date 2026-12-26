module counter (
    input wire clk,
    input wire rst_n, 
    output reg [3:0] q
);

    wire [3:0] d; 

    // combinational logic
    assign d[0] = ~q[0];
    assign d[1] = q[1] ^ q[0];
    assign d[2] = q[2] ^ (q[0]&q[1]);
    assign d[3] = q[3] ^ (q[0]&q[1]&q[2]);

    // sequential logic

    always @(posedge clk) begin
        if (!rst_n)
            q <= 4'b0000;
        else
            q<= d; 
    end
endmodule




