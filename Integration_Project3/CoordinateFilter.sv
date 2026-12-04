`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Xinyi
// 
// Create Date: 12/04/2026 12:53:22 AM
// Design Name: 
// Module Name: CoordinateFilter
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


module CoordinateFilter #(
    parameter int MAX_JUMP = 10
)(
    input logic clk,
    input logic reset,

    input logic [5:0] darkest_x,
    input logic [5:0] darkest_y,
    input logic darkest_valid,

    output logic [5:0] filtered_x,
    output logic [5:0] filtered_y,
    output logic filtered_valid
);

    logic has_previous;

    logic [5:0] dx;
    logic [5:0] dy;
    logic [6:0] distance;

    // Calculate Manhattan distance
    always_comb begin
        if (darkest_x >= filtered_x)
            dx = darkest_x - filtered_x;
        else
            dx = filtered_x - darkest_x;

        if (darkest_y >= filtered_y)
            dy = darkest_y - filtered_y;
        else
            dy = filtered_y - darkest_y;

        distance = {1'b0, dx} + {1'b0, dy};
    end

    // Filter abnormal coordinate changes
    always_ff @(posedge clk) begin
        if (reset) begin
            filtered_x     <= 0;
            filtered_y     <= 0;
            filtered_valid <= 0;
            has_previous   <= 0;
        end
        else begin
            filtered_valid <= 0;

            if (darkest_valid) begin

                // Accept the first valid position
                if (!has_previous) begin
                    filtered_x   <= darkest_x;
                    filtered_y   <= darkest_y;
                    has_previous <= 1;
                end

                // Accept reasonable coordinate changes
                else if (distance <= MAX_JUMP) begin
                    filtered_x <= darkest_x;
                    filtered_y <= darkest_y;
                end

                // Otherwise retain the previous position

                filtered_valid <= 1;
            end
        end
    end

endmodule
