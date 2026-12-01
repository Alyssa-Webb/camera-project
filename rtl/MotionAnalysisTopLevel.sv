`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Xinyi
// 
// Create Date: 11/19/2026 11:37:30 PM
// Design Name: 
// Module Name: MotionAnalysisTopLevel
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


module MotionAnalysisTopLevel #(
    parameter int THRESHOLD = 5
)(
    input  logic       clk,
    input  logic       reset,

    input  logic [7:0] pixel_value,
    input  logic [5:0] pixel_x,
    input  logic [5:0] pixel_y,
    input  logic       pixel_valid,
    input  logic       frame_end,

    output logic [5:0] darkest_x,
    output logic [5:0] darkest_y,
    output logic       darkest_valid,
    output logic       movement_detected
);

    // Find the darkest point in each frame
    DarkestPoint darkest_detector (
        .clk           (clk),
        .reset         (reset),
        .pixel_value   (pixel_value),
        .pixel_x       (pixel_x),
        .pixel_y       (pixel_y),
        .pixel_valid   (pixel_valid),
        .frame_end     (frame_end),
        .darkest_x     (darkest_x),
        .darkest_y     (darkest_y),
        .darkest_valid (darkest_valid)
    );

    // Compare darkest point positions between frames
    MovementDetector #(
        .THRESHOLD(THRESHOLD)
    ) movement_detector (
        .clk               (clk),
        .reset             (reset),
        .darkest_x         (darkest_x),
        .darkest_y         (darkest_y),
        .darkest_valid     (darkest_valid),
        .movement_detected (movement_detected)
    );

endmodule
