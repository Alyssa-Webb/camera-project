`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 01:53:08 AM
// Design Name: 
// Module Name: CoordinateCDC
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


module CoordinateCDC (
    input logic sys_clk,
    input logic pixel_clk,
    input logic sys_reset,
    input logic pixel_reset,

    input logic [5:0] darkest_x,
    input logic [5:0] darkest_y,
    input logic darkest_valid,
    input logic movement_detected,

    output logic [5:0] display_x,
    output logic [5:0] display_y,
    output logic display_movement,
    output logic display_valid
);

    // Delay valid to align with MovementDetector
    logic valid_delay;

    // Hold the complete data during transfer
    logic [12:0] transfer_data;

    // Handshake signals
    logic request;
    logic acknowledge;

    // Synchronize request into pixel clock domain
    (* ASYNC_REG = "TRUE" *) logic req_meta;
    (* ASYNC_REG = "TRUE" *) logic req_sync;

    // Synchronize acknowledge into system clock domain
    (* ASYNC_REG = "TRUE" *) logic ack_meta;
    (* ASYNC_REG = "TRUE" *) logic ack_sync;

    // ==========================================
    // 1. System Clock Domain (100 MHz)
    // ==========================================

    always_ff @(posedge sys_clk) begin
        if (sys_reset) begin
            valid_delay   <= 0;
            transfer_data <= 0;
            request       <= 0;
            ack_meta      <= 0;
            ack_sync      <= 0;
        end
        else begin

            // Align coordinates and movement status
            valid_delay <= darkest_valid;

            // Receive acknowledgement
            ack_meta <= acknowledge;
            ack_sync <= ack_meta;

            // Send new data when previous transfer is complete
            if (valid_delay && (request == ack_sync)) begin

                transfer_data <= {
                    darkest_x,
                    darkest_y,
                    movement_detected
                };

                request <= ~request;
            end
        end
    end

    // ==========================================
    // 2. Pixel Clock Domain (25 MHz)
    // ==========================================

    always_ff @(posedge pixel_clk) begin
        if (pixel_reset) begin
            req_meta         <= 0;
            req_sync         <= 0;
            acknowledge      <= 0;

            display_x        <= 0;
            display_y        <= 0;
            display_movement <= 0;
            display_valid    <= 0;
        end
        else begin

            // Synchronize incoming request
            req_meta <= request;
            req_sync <= req_meta;

            // Receive a new coordinate update
            if (req_sync != acknowledge) begin

                display_x        <= transfer_data[12:7];
                display_y        <= transfer_data[6:1];
                display_movement <= transfer_data[0];

                display_valid <= 1;

                // Confirm that data has been received
                acknowledge <= req_sync;
            end
        end
    end

endmodule
