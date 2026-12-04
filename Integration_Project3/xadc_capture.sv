`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 10:42:21 PM
// Design Name: 
// Module Name: xadc_capture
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


module xadc_capture (
    input logic clk,
    input logic vauxp0,
    input logic vauxn0,

    output logic [11:0] sample = '0,
    output logic sample_valid = 1'b0
);

    logic [15:0] adc_data;
    logic adc_ready;
    logic adc_eoc;

    // XADC Wizard IP
    xadc_wiz_0 adc (
        // Clock and analog inputs
        .dclk_in     (clk),
        .vauxp0      (vauxp0),
        .vauxn0      (vauxn0),

        // DRP interface
        .daddr_in    (7'h10),
        .den_in      (adc_eoc),
        .di_in       (16'b0),
        .dwe_in      (1'b0),

        // ADC results
        .do_out      (adc_data),
        .drdy_out    (adc_ready),
        .eoc_out     (adc_eoc),

        // Unused analog inputs
        .vp_in       (1'b0),
        .vn_in       (1'b0),

        // Unused outputs
        .busy_out    (),
        .channel_out (),
        .eos_out     (),
        .alarm_out   ()
    );

    // Extract the 12-bit ADC result
    always_ff @(posedge clk) begin
        sample_valid <= adc_ready;

        if (adc_ready)
            sample <= adc_data[15:4];
    end

endmodule
