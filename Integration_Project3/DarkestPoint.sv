`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Xinyi
// 
// Create Date: 11/19/2026 10:56:08 PM
// Design Name: 
// Module Name: DarkestPoint
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module DarkestPoint (
    input  logic       clk,
    input  logic       reset,

    input  logic [7:0] pixel_value,
    input  logic [5:0] pixel_x,
    input  logic [5:0] pixel_y,
    input  logic       pixel_valid,
    input  logic       frame_end,

    output logic [5:0] darkest_x,
    output logic [5:0] darkest_y,
    output logic       darkest_valid
);

    logic [7:0] min_brightness;
    logic [5:0] min_x;
    logic [5:0] min_y;
    logic       found_pixel;

    always_ff @(posedge clk) begin
        if (reset) begin
            min_brightness <= 8'hFF;
            min_x          <= 0;
            min_y          <= 0;
            found_pixel    <= 0;

            darkest_x      <= 0;
            darkest_y      <= 0;
            darkest_valid  <= 0;
        end
        else begin
            darkest_valid <= 0;

            if (frame_end) begin
                if (found_pixel) begin
                    darkest_x     <= min_x;
                    darkest_y     <= min_y;
                    darkest_valid <= 1;
                end

                min_brightness <= 8'hFF;
                min_x          <= 0;
                min_y          <= 0;
                found_pixel    <= 0;
            end
            else if (pixel_valid) begin
                if (!found_pixel ||
                    pixel_value < min_brightness) begin
                    min_brightness <= pixel_value;
                    min_x          <= pixel_x;
                    min_y          <= pixel_y;
                    found_pixel    <= 1;
                end
            end
        end
    end

endmodule
