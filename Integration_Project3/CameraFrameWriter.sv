`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 10:51:09 PM
// Design Name: 
// Module Name: CameraFrameWriter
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

module CameraFrameWriter (
    input logic [7:0] pixel_value,
    input logic [5:0] pixel_x,
    input logic [5:0] pixel_y,
    input logic pixel_valid,

    output logic write_enable,
    output logic [11:0] write_addr,
    output logic [7:0] write_data
);

    always_comb begin

        // Default outputs
        write_enable = 1'b0;
        write_addr   = 12'd0;
        write_data   = 8'd0;

        // Write only valid pixels within the image
        if (pixel_valid &&
            pixel_x < 6'd48 &&
            pixel_y < 6'd48) begin

            write_enable = 1'b1;

            // Convert 2D coordinates to a memory address
            write_addr = pixel_y * 12'd48 + pixel_x;

            // Store the grayscale pixel value
            write_data = pixel_value;
        end
    end

endmodule
