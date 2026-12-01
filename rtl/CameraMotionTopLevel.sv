`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/20/2026 02:54:42 AM
// Design Name: 
// Module Name: CameraMotionTopLevel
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


module CameraMotionTopLevel #(
    parameter int COLS = 48,
    parameter int ROWS = 48,
    parameter int START_DELAY = 1050,
    parameter int WINDOW_END = 6050,
    parameter int THRESHOLD = 5
)(
    input  logic        clk,
    input  logic        reset,

    input  logic        csync,
    input  logic        vsync,

    input  logic [11:0] adc_sample,
    input  logic        adc_valid,

    output logic [7:0]  pixel_value,
    output logic [5:0]  pixel_x,
    output logic [5:0]  pixel_y,
    output logic        pixel_valid,
    output logic        frame_end,

    output logic [5:0]  darkest_x,
    output logic [5:0]  darkest_y,
    output logic        darkest_valid,
    output logic        movement_detected
);

    // Convert ADC samples into valid pixel data
    VideoCaptureController #(
        .COLS(COLS),
        .ROWS(ROWS),
        .START_DELAY(START_DELAY),
        .WINDOW_END(WINDOW_END),
        .SKIP_LINES(0)
    ) video_capture (
        .clk(clk),
        .reset(reset),
        .csync(csync),
        .vsync(vsync),
        .adc_sample(adc_sample),
        .adc_valid(adc_valid),
        .pixel_value(pixel_value),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .pixel_valid(pixel_valid),
        .frame_end(frame_end)
    );

    // Find darkest point and detect movement
    MotionAnalysisTopLevel #(
        .THRESHOLD(THRESHOLD)
    ) motion_analysis (
        .clk(clk),
        .reset(reset),
        .pixel_value(pixel_value),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .pixel_valid(pixel_valid),
        .frame_end(frame_end),
        .darkest_x(darkest_x),
        .darkest_y(darkest_y),
        .darkest_valid(darkest_valid),
        .movement_detected(movement_detected)
    );

endmodule
