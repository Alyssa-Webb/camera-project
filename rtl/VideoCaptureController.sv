`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/20/2026 01:27:33 AM
// Design Name: 
// Module Name: VideoCaptureController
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


module VideoCaptureController #(
    parameter int COLS = 48,
    parameter int ROWS = 48,
    parameter int START_DELAY = 1170,
    parameter int WINDOW_END = 5970,
    parameter int SKIP_LINES = 0
)(
    input logic clk,
    input logic reset,

    input logic csync,
    input logic vsync,

    input logic [11:0] adc_sample,
    input logic adc_valid,

    output logic [7:0] pixel_value,
    output logic [5:0] pixel_x,
    output logic [5:0] pixel_y,
    output logic pixel_valid,
    output logic frame_end
);

    typedef enum logic [2:0] {
        WAIT_FRAME  = 3'b000,
        WAIT_LINE   = 3'b001,
        WAIT_ACTIVE = 3'b010,
        CAPTURE     = 3'b011,
        LINE_DONE   = 3'b100
    } state_t;

    state_t state;

    logic csync_meta, csync_sync, csync_prev;
    logic vsync_meta, vsync_sync, vsync_prev;

    logic csync_fall;
    logic vsync_rise;

    logic [12:0] line_timer;
    logic [5:0] pixel_count;
    logic [5:0] row_count;
    logic [8:0] line_count;

    logic field_select;

    assign csync_fall = csync_prev && !csync_sync;
    assign vsync_rise = !vsync_prev && vsync_sync;

    // Synchronize external digital signals
    always_ff @(posedge clk) begin
        if (reset) begin
            csync_meta <= 1;
            csync_sync <= 1;
            csync_prev <= 1;

            vsync_meta <= 1;
            vsync_sync <= 1;
            vsync_prev <= 1;
        end
        else begin
            csync_meta <= csync;
            csync_sync <= csync_meta;
            csync_prev <= csync_sync;

            vsync_meta <= vsync;
            vsync_sync <= vsync_meta;
            vsync_prev <= vsync_sync;
        end
    end

    // Capture controller
    always_ff @(posedge clk) begin
        if (reset) begin
            state <= WAIT_FRAME;

            line_timer <= 0;
            pixel_count <= 0;
            row_count <= 0;
            line_count <= 0;

            field_select <= 0;

            pixel_value <= 0;
            pixel_x <= 0;
            pixel_y <= 0;
            pixel_valid <= 0;
            frame_end <= 0;
        end
        else begin
            pixel_valid <= 0;
            frame_end <= 0;

            // Abort current capture during VSYNC
            if (!vsync_sync) begin
                state <= WAIT_FRAME;
                line_timer <= 0;
                pixel_count <= 0;
                row_count <= 0;
                line_count <= 0;
            end
            else begin
                case (state)

                    WAIT_FRAME: begin
                        if (vsync_rise) begin
                            field_select <= ~field_select;

                            if (!field_select) begin
                                line_count <= 0;
                                row_count <= 0;
                                state <= WAIT_LINE;
                            end
                        end
                    end

                    WAIT_LINE: begin
                        if (csync_fall) begin
                            line_timer <= 0;
                            pixel_count <= 0;
                            state <= WAIT_ACTIVE;
                        end
                    end

                    WAIT_ACTIVE: begin
                        line_timer <= line_timer + 1;

                        if (line_timer >= START_DELAY)
                            state <= CAPTURE;
                    end

                    CAPTURE: begin
                        line_timer <= line_timer + 1;

                        if (adc_valid &&
                            pixel_count < COLS &&
                            line_timer < WINDOW_END) begin

                            pixel_value <= adc_sample[11:4];
                            pixel_x <= pixel_count;
                            pixel_y <= row_count;
                            pixel_valid <= 1;

                            pixel_count <= pixel_count + 1;
                        end

                        if (pixel_count >= COLS ||
                            line_timer >= WINDOW_END)
                            state <= LINE_DONE;
                    end

                    LINE_DONE: begin
                        if (line_count >= SKIP_LINES &&
                            row_count == ROWS - 1) begin

                            frame_end <= 1;
                            state <= WAIT_FRAME;
                        end
                        else begin
                            line_count <= line_count + 1;

                            if (line_count >= SKIP_LINES)
                                row_count <= row_count + 1;

                            state <= WAIT_LINE;
                        end
                    end

                    default: state <= WAIT_FRAME;

                endcase
            end
        end
    end

endmodule
