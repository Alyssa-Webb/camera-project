`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2026 10:57:44 PM
// Design Name: 
// Module Name: DarkestPoint_tb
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


module DarkestPoint_tb;

    logic clk = 0;
    logic reset = 0;

    logic [7:0] pixel_value = 0;
    logic [5:0] pixel_x = 0;
    logic [5:0] pixel_y = 0;
    logic pixel_valid = 0;
    logic frame_end = 0;

    logic [5:0] darkest_x;
    logic [5:0] darkest_y;
    logic darkest_valid;

    // 100 MHz clock
    always #5 clk = ~clk;

    // Instantiate the module
    DarkestPoint dut (
        .clk(clk),
        .reset(reset),
        .pixel_value(pixel_value),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .pixel_valid(pixel_valid),
        .frame_end(frame_end),
        .darkest_x(darkest_x),
        .darkest_y(darkest_y),
        .darkest_valid(darkest_valid)
    );

    // Send one pixel
    task automatic send_pixel(
        input logic [5:0] x,
        input logic [5:0] y,
        input logic [7:0] brightness
    );
        @(negedge clk);
        pixel_x = x;
        pixel_y = y;
        pixel_value = brightness;
        pixel_valid = 1;

        @(negedge clk);
        pixel_valid = 0;
    endtask

    // Finish one frame and check the result
    task automatic finish_frame(
        input logic expected_valid,
        input logic [5:0] expected_x,
        input logic [5:0] expected_y
    );
        @(negedge clk);
        frame_end = 1;

        @(negedge clk);
        frame_end = 0;

        if (darkest_valid !== expected_valid)
            $error("Valid mismatch");

        if (expected_valid &&
            (darkest_x !== expected_x ||
             darkest_y !== expected_y))
            $error("Position mismatch: expected (%0d,%0d), got (%0d,%0d)",
                   expected_x, expected_y,
                   darkest_x, darkest_y);
        else if (darkest_valid === expected_valid)
            $display("PASS: valid=%0b, position=(%0d,%0d)",
                     darkest_valid, darkest_x, darkest_y);
    endtask

    initial begin
        // Reset
        reset = 1;
        repeat (2) @(negedge clk);
        reset = 0;

        // Test 1: Darkest pixel at (2,2)
        $display("Test 1: Find darkest pixel");
        send_pixel(0, 0, 180);
        send_pixel(1, 0, 120);
        send_pixel(2, 2, 20);
        send_pixel(3, 2, 90);
        finish_frame(1, 2, 2);

        // Test 2: New frame, new location
        $display("Test 2: New frame");
        send_pixel(1, 1, 100);
        send_pixel(5, 3, 10);
        send_pixel(4, 4, 80);
        finish_frame(1, 5, 3);

        // Test 3: Equal brightness
        $display("Test 3: Equal minimum");
        send_pixel(3, 3, 15);
        send_pixel(6, 6, 15);
        send_pixel(2, 2, 90);
        finish_frame(1, 3, 3);

        // Test 4: Empty frame
        $display("Test 4: Empty frame");
        finish_frame(0, 0, 0);

        // Test 5: Reset during frame
        $display("Test 5: Reset");
        send_pixel(7, 7, 5);

        @(negedge clk);
        reset = 1;
        @(negedge clk);
        reset = 0;

        send_pixel(4, 2, 30);
        finish_frame(1, 4, 2);

        $display("All tests completed.");
        $finish;
    end

endmodule
