`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Xinyi
// 
// Create Date: 11/19/2026 11:26:00 PM
// Design Name: 
// Module Name: MovementDetector_tb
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


module MovementDetector_tb;

    logic clk = 0;
    logic reset = 0;

    logic [5:0] darkest_x = 0;
    logic [5:0] darkest_y = 0;
    logic       darkest_valid = 0;

    logic movement_detected;

    int test_count = 0;
    int pass_count = 0;

    // 100 MHz clock
    always #5 clk = ~clk;

    // Instantiate MovementDetector
    MovementDetector #(
        .THRESHOLD(5)
    ) dut (
        .clk(clk),
        .reset(reset),
        .darkest_x(darkest_x),
        .darkest_y(darkest_y),
        .darkest_valid(darkest_valid),
        .movement_detected(movement_detected)
    );

    // Send the darkest point of one frame
    task automatic send_frame(
        input logic [5:0] x,
        input logic [5:0] y
    );
        @(negedge clk);
        darkest_x = x;
        darkest_y = y;
        darkest_valid = 1;

        @(negedge clk);
        darkest_valid = 0;
    endtask

    // Check movement detection result
    task automatic check_result(
        input logic expected,
        input string test_name
    );
        test_count++;

        if (movement_detected !== expected) begin
            $error("FAIL: %s, expected=%0b, got=%0b",
                   test_name, expected, movement_detected);
        end
        else begin
            pass_count++;
            $display("PASS: %s, movement=%0b",
                     test_name, movement_detected);
        end
    endtask

    initial begin
        // Reset
        reset = 1;
        repeat (2) @(negedge clk);
        reset = 0;

        // Test 1: First frame initializes position
        send_frame(2, 2);
        check_result(0, "First frame");

        // Test 2: Small movement (distance = 4)
        send_frame(5, 3);
        check_result(0, "Small movement");

        // Test 3: Large movement (distance = 17)
        send_frame(15, 10);
        check_result(1, "Large movement");

        // Test 4: Same position (distance = 0)
        send_frame(15, 10);
        check_result(0, "Same position");

        // Test 5: Distance exactly equals threshold
        send_frame(18, 12);
        check_result(0, "Equal to threshold");

        // Test 6: Distance greater than threshold
        send_frame(25, 15);
        check_result(1, "Above threshold");

        // Test 7: Invalid frame should not update
        @(negedge clk);
        darkest_x = 40;
        darkest_y = 40;
        darkest_valid = 0;

        repeat (3) @(negedge clk);
        check_result(1, "Invalid frame ignored");

        // Test 8: Next valid frame compares against
        // the last valid position (25,15)
        send_frame(26, 15);
        check_result(0, "Previous valid position");

        // Test 9: Reset clears previous position
        @(negedge clk);
        reset = 1;
        @(negedge clk);
        check_result(0, "Reset");

        reset = 0;
        send_frame(40, 40);
        check_result(0, "First frame after reset");

        $display("--------------------------------");
        $display("Tests passed: %0d / %0d",
                 pass_count, test_count);
        $display("--------------------------------");

        if (pass_count == test_count)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "Some tests failed");

        $finish;
    end

endmodule
