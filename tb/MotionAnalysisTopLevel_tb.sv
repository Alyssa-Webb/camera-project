`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2026 11:39:45 PM
// Design Name: 
// Module Name: MotionAnalysisTopLevel_tb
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


module MotionAnalysisTopLevel_tb;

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
    logic movement_detected;

    int test_count = 0;
    int pass_count = 0;

    // 100 MHz clock
    always #5 clk = ~clk;

    // Instantiate the integrated module
    MotionAnalysisTopLevel #(
        .THRESHOLD(5)
    ) dut (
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

    // Send one valid pixel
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

    // Finish a frame and check both modules
    task automatic finish_frame(
        input logic [5:0] expected_x,
        input logic [5:0] expected_y,
        input logic expected_movement
    );
        @(negedge clk);
        frame_end = 1;

        @(negedge clk);
        frame_end = 0;

        // DarkestPoint output should now be valid
        if (darkest_valid !== 1'b1)
            $error("Darkest point result not valid");

        // Check detected position
        if (darkest_x !== expected_x ||
            darkest_y !== expected_y)
            $error("Position mismatch: expected (%0d,%0d), got (%0d,%0d)",
                   expected_x, expected_y,
                   darkest_x, darkest_y);

        // MovementDetector processes darkest_valid
        // on the next rising edge
        @(negedge clk);

        test_count++;

        if (movement_detected !== expected_movement) begin
            $error("Movement mismatch: expected %0b, got %0b",
                   expected_movement, movement_detected);
        end
        else begin
            pass_count++;
            $display("PASS: Frame %0d, darkest=(%0d,%0d), movement=%0b",
                     test_count, darkest_x, darkest_y,
                     movement_detected);
        end
    endtask

    initial begin
        // Reset
        reset = 1;
        repeat (2) @(negedge clk);
        reset = 0;

        // Frame 1: Darkest at (2,2)
        send_pixel(0, 0, 180);
        send_pixel(2, 2, 20);
        send_pixel(4, 4, 90);
        finish_frame(2, 2, 0);

        // Frame 2: Small movement, distance = 4
        send_pixel(1, 1, 100);
        send_pixel(5, 3, 10);
        send_pixel(6, 6, 80);
        finish_frame(5, 3, 0);

        // Frame 3: Large movement, distance = 17
        send_pixel(3, 3, 90);
        send_pixel(15, 10, 5);
        send_pixel(8, 8, 70);
        finish_frame(15, 10, 1);

        // Frame 4: Small movement, distance = 2
        send_pixel(16, 11, 8);
        send_pixel(20, 20, 100);
        finish_frame(16, 11, 0);

        // Frame 5: Large movement, distance = 23
        send_pixel(30, 20, 3);
        send_pixel(10, 10, 90);
        finish_frame(30, 20, 1);

        $display("Simulation Results:");
        $display("Tests passed: %0d / %0d",
                 pass_count, test_count);

        if (pass_count == test_count)
            $display("ALL INTEGRATION TESTS PASSED");
        else
            $fatal(1, "Integration tests failed");

        $finish;
    end

endmodule
