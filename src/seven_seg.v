`timescale 1ns / 1ns
// seven_seg.v
// Converts the seconds left (0-63) into two 7-segment patterns (tens and ones).
// Purely behavioral: a function holds the BCD-to-7-segment case table.
// Segment order is {g,f,e,d,c,b,a}, active low (0 = segment ON).
module seven_seg (
    input  wire [5:0] value,
    output reg  [6:0] seg_tens,
    output reg  [6:0] seg_ones
);
    function [6:0] decode;
        input [3:0] d;
        begin
            case (d)
                4'd0: decode = 7'b1000000;
                4'd1: decode = 7'b1111001;
                4'd2: decode = 7'b0100100;
                4'd3: decode = 7'b0110000;
                4'd4: decode = 7'b0011001;
                4'd5: decode = 7'b0010010;
                4'd6: decode = 7'b0000010;
                4'd7: decode = 7'b1111000;
                4'd8: decode = 7'b0000000;
                4'd9: decode = 7'b0010000;
                default: decode = 7'b1111111;   // blank
            endcase
        end
    endfunction

    always @(*) begin
        seg_tens = decode(value / 10);
        seg_ones = decode(value % 10);
    end
endmodule
