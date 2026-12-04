`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 12:54:45 AM
// Design Name: 
// Module Name: CoordinateFilter_tb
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


module CoordinateFilter_tb;

    logic clk;
    logic reset;

    logic [5:0] darkest_x;
    logic [5:0] darkest_y;
    logic darkest_valid;

    logic [5:0] filtered_x;
    logic [5:0] filtered_y;
    logic filtered_valid;

    int passed = 0;
    int failed = 0;

    // Instantiate DUT
    CoordinateFilter #(
        .MAX_JUMP(10)
    ) dut (
        .clk(clk),
        .reset(reset),
        .darkest_x(darkest_x),
        .darkest_y(darkest_y),
        .darkest_valid(darkest_valid),
        .filtered_x(filtered_x),
        .filtered_y(filtered_y),
        .filtered_valid(filtered_valid)
    );

    // 100 MHz clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Send coordinates and check results
    task automatic test_case(
        input string test_name,
        input logic [5:0] input_x,
        input logic [5:0] input_y,
        input logic input_valid,
        input logic [5:0] expected_x,
        input logic [5:0] expected_y,
        input logic expected_valid
    );

        @(negedge clk);

        darkest_x = input_x;
        darkest_y = input_y;
        darkest_valid = input_valid;

        @(posedge clk);
        #1;

        if (filtered_x === expected_x &&
            filtered_y === expected_y &&
            filtered_valid === expected_valid) begin

            passed++;

            $display(
                "PASS: %s | Input=(%0d,%0d) Output=(%0d,%0d) Valid=%b",
                test_name,
                input_x, input_y,
                filtered_x, filtered_y,
                filtered_valid
            );
        end
        else begin

            failed++;

            $display(
                "FAIL: %s | Expected=(%0d,%0d,%b) Actual=(%0d,%0d,%b)",
                test_name,
                expected_x, expected_y, expected_valid,
                filtered_x, filtered_y, filtered_valid
            );
        end

        // Remove valid signal
        @(negedge clk);
        darkest_valid = 0;

        @(posedge clk);
        #1;

        // Verify valid is a one-clock pulse
        if (filtered_valid !== 1'b0) begin
            failed++;
            $display("FAIL: filtered_valid did not clear");
        end

    endtask

    initial begin

        reset = 1;
        darkest_x = 0;
        darkest_y = 0;
        darkest_valid = 0;

        repeat (3) @(negedge clk);
        reset = 0;

        // Case 1: First valid position
        test_case(
            "First frame",
            10, 10, 1,
            10, 10, 1
        );

        // Case 2: Small movement
        test_case(
            "Small movement",
            12, 11, 1,
            12, 11, 1
        );

        // Case 3: Reject abnormal jump
        test_case(
            "Abnormal jump",
            40, 40, 1,
            12, 11, 1
        );

        // Case 4: Return to normal position
        test_case(
            "Recovery",
            14, 12, 1,
            14, 12, 1
        );

        // Case 5: Distance equals MAX_JUMP
        test_case(
            "Distance = 10",
            20, 16, 1,
            20, 16, 1
        );

        // Case 6: Distance exceeds MAX_JUMP
        test_case(
            "Distance = 11",
            27, 20, 1,
            20, 16, 1
        );

        // Case 7: Movement in reverse direction
        test_case(
            "Reverse movement",
            16, 13, 1,
            16, 13, 1
        );

        // Case 8: Same position
        test_case(
            "Same position",
            16, 13, 1,
            16, 13, 1
        );

        // Case 9: Invalid input
        test_case(
            "Invalid input",
            40, 40, 0,
            16, 13, 0
        );

        // Reset the filter
        @(negedge clk);
        reset = 1;

        repeat (3) @(negedge clk);
        reset = 0;

        // Case 10: First position after reset
        test_case(
            "First frame after reset",
            45, 45, 1,
            45, 45, 1
        );

        // Test summary
        $display("--------------------------------");
        $display("CoordinateFilter Test Summary");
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
