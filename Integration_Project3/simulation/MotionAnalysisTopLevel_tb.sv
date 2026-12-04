`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 01:28:39 AM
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

    logic clk;
    logic reset;

    logic [7:0] pixel_value;
    logic [5:0] pixel_x;
    logic [5:0] pixel_y;
    logic pixel_valid;
    logic frame_end;

    logic [5:0] darkest_x;
    logic [5:0] darkest_y;
    logic darkest_valid;
    logic movement_detected;

    int passed = 0;
    int failed = 0;

    MotionAnalysisTopLevel #(
        .THRESHOLD(5),
        .MAX_JUMP(10)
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

    // 100 MHz clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Send one valid pixel
    task automatic send_pixel(
        input logic [7:0] value,
        input logic [5:0] x,
        input logic [5:0] y
    );

        @(negedge clk);
        pixel_value = value;
        pixel_x = x;
        pixel_y = y;
        pixel_valid = 1;

        @(negedge clk);
        pixel_valid = 0;

    endtask

    // Test one complete frame
    task automatic test_frame(
        input string test_name,
        input logic [5:0] raw_x,
        input logic [5:0] raw_y,
        input logic [5:0] expected_x,
        input logic [5:0] expected_y,
        input logic expected_movement,
        input logic empty_frame
    );

        logic valid_ok;

        if (!empty_frame) begin

            // Brighter pixel before the darkest point
            send_pixel(150, 0, 0);

            // Darkest pixel
            send_pixel(10, raw_x, raw_y);

            // Brighter pixel after the darkest point
            send_pixel(200, 47, 47);

        end

        // End the current frame
        @(negedge clk);
        pixel_valid = 0;
        frame_end = 1;

        @(posedge clk);
        #1;

        // Filter output should not be ready yet
        valid_ok = (darkest_valid === 1'b0);

        @(negedge clk);
        frame_end = 0;

        // CoordinateFilter updates
        @(posedge clk);
        #1;

        valid_ok = valid_ok &&
                   (darkest_valid === !empty_frame);

        // MovementDetector updates one cycle later
        @(posedge clk);
        #1;

        valid_ok = valid_ok &&
                   (darkest_valid === 1'b0);

        // Check final outputs
        if (darkest_x === expected_x &&
            darkest_y === expected_y &&
            movement_detected === expected_movement &&
            valid_ok) begin

            passed++;

            $display(
                "PASS: %s | Output=(%0d,%0d) Movement=%b",
                test_name,
                darkest_x,
                darkest_y,
                movement_detected
            );

        end
        else begin

            failed++;

            $display(
                "FAIL: %s | Expected=(%0d,%0d,%b) Actual=(%0d,%0d,%b) Valid_OK=%b",
                test_name,
                expected_x,
                expected_y,
                expected_movement,
                darkest_x,
                darkest_y,
                movement_detected,
                valid_ok
            );

        end

    endtask

    initial begin

        reset = 1;
        pixel_value = 0;
        pixel_x = 0;
        pixel_y = 0;
        pixel_valid = 0;
        frame_end = 0;

        repeat (3) @(negedge clk);
        reset = 0;

        test_frame(
            "First frame",
            10, 10, 10, 10, 0, 0
        );

        test_frame(
            "Small movement",
            12, 11, 12, 11, 0, 0
        );

        test_frame(
            "Abnormal jump",
            40, 40, 12, 11, 0, 0
        );

        test_frame(
            "Recovery",
            14, 12, 14, 12, 0, 0
        );

        test_frame(
            "Movement detected",
            20, 16, 20, 16, 1, 0
        );

        test_frame(
            "Jump exceeds threshold",
            27, 20, 20, 16, 0, 0
        );

        test_frame(
            "Reverse movement",
            16, 13, 16, 13, 1, 0
        );

        test_frame(
            "Same position",
            16, 13, 16, 13, 0, 0
        );

        test_frame(
            "Empty frame",
            0, 0, 16, 13, 0, 1
        );

        // Reset the entire analysis system
        @(negedge clk);
        reset = 1;

        repeat (3) @(negedge clk);
        reset = 0;

        test_frame(
            "First frame after reset",
            45, 45, 45, 45, 0, 0
        );

        $display("--------------------------------");
        $display("MotionAnalysis Integration Summary");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("--------------------------------");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "SOME TESTS FAILED");

        $finish;

    end

endmodule
