`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2026 11:22:27 PM
// Design Name: 
// Module Name: MovementDetector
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


module MovementDetector #(
    parameter int THRESHOLD = 5
)(
    input  logic       clk,
    input  logic       reset,

    input  logic [5:0] darkest_x,
    input  logic [5:0] darkest_y,
    input  logic       darkest_valid,

    output logic       movement_detected
);

    logic [5:0] previous_x;
    logic [5:0] previous_y;
    logic       has_previous;

    logic [5:0] dx;
    logic [5:0] dy;
    logic [6:0] distance;

    // Calculate absolute coordinate differences
    always_comb begin
        if (darkest_x >= previous_x)
            dx = darkest_x - previous_x;
        else
            dx = previous_x - darkest_x;

        if (darkest_y >= previous_y)
            dy = darkest_y - previous_y;
        else
            dy = previous_y - darkest_y;

        distance = {1'b0, dx} + {1'b0, dy};
    end

    // Compare consecutive frames
    always_ff @(posedge clk) begin
        if (reset) begin
            previous_x       <= 0;
            previous_y       <= 0;
            has_previous     <= 0;
            movement_detected <= 0;
        end
        else begin
            if (darkest_valid) begin

                if (has_previous)
                    movement_detected <= (distance > THRESHOLD);
                else
                    movement_detected <= 0;

                previous_x <= darkest_x;
                previous_y <= darkest_y;
                has_previous <= 1;
            end
        end
    end

endmodule
