`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 01:54:17 AM
// Design Name: 
// Module Name: CoordinateCDC_tb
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


module CoordinateCDC_tb;

    logic sys_clk;
    logic pixel_clk;
    logic sys_reset;
    logic pixel_reset;

    logic [5:0] darkest_x;
    logic [5:0] darkest_y;
    logic darkest_valid;
    logic movement_detected;

    logic [5:0] display_x;
    logic [5:0] display_y;
    logic display_movement;
    logic display_valid;

    int passed = 0;
    int failed = 0;

    CoordinateCDC dut (
        .sys_clk(sys_clk),
        .pixel_clk(pixel_clk),
        .sys_reset(sys_reset),
        .pixel_reset(pixel_reset),

        .darkest_x(darkest_x),
        .darkest_y(darkest_y),
        .darkest_valid(darkest_valid),
        .movement_detected(movement_detected),

        .display_x(display_x),
        .display_y(display_y),
        .display_movement(display_movement),
        .display_valid(display_valid)
    );

    // 100 MHz system clock
    initial sys_clk = 0;
    always #5 sys_clk = ~sys_clk;

    // 25 MHz pixel clock
    initial pixel_clk = 0;
    always #20 pixel_clk = ~pixel_clk;

    // Check display outputs
    task automatic check_result(
        input string test_name,
        input logic [5:0] expected_x,
        input logic [5:0] expected_y,
        input logic expected_movement,
        input logic expected_valid
    );

        if (display_x === expected_x &&
            display_y === expected_y &&
            display_movement === expected_movement &&
            display_valid === expected_valid) begin

            passed++;

            $display(
                "PASS: %s | Display=(%0d,%0d) Movement=%b Valid=%b",
                test_name,
                display_x,
                display_y,
                display_movement,
                display_valid
            );

        end
        else begin

            failed++;

            $display(
                "FAIL: %s | Expected=(%0d,%0d,%b,%b) Actual=(%0d,%0d,%b,%b)",
                test_name,
                expected_x,
                expected_y,
                expected_movement,
                expected_valid,
                display_x,
                display_y,
                display_movement,
                display_valid
            );

        end

    endtask

    // Simulate one analysis result
    task automatic send_coordinates(
        input logic [5:0] x,
        input logic [5:0] y,
        input logic movement
    );

        @(negedge sys_clk);

        darkest_x = x;
        darkest_y = y;
        darkest_valid = 1;

        // Valid lasts for only one system clock cycle
        @(negedge sys_clk);
        darkest_valid = 0;

        // MovementDetector updates one cycle later
        movement_detected = movement;

        // Allow the handshake to complete
        repeat (6) @(posedge pixel_clk);
        #1;

    endtask

    initial begin

        sys_reset = 1;
        pixel_reset = 1;

        darkest_x = 0;
        darkest_y = 0;
        darkest_valid = 0;
        movement_detected = 0;

        repeat (4) @(negedge pixel_clk);

        sys_reset = 0;
        pixel_reset = 0;

        // Case 1: First valid coordinates
        send_coordinates(10, 10, 0);
        check_result("First frame", 10, 10, 0, 1);

        // Case 2: Normal coordinate update
        send_coordinates(12, 11, 0);
        check_result("Normal update", 12, 11, 0, 1);

        // Case 3: Movement detected
        send_coordinates(20, 16, 1);
        check_result("Movement detected", 20, 16, 1, 1);

        // Case 4: Movement status clears
        send_coordinates(20, 16, 0);
        check_result("Movement cleared", 20, 16, 0, 1);

        // Case 5: Boundary coordinates
        send_coordinates(47, 47, 1);
        check_result("Boundary coordinates", 47, 47, 1, 1);

        // Case 6: Invalid input should not update display
        @(negedge sys_clk);

        darkest_x = 30;
        darkest_y = 30;
        darkest_valid = 0;
        movement_detected = 0;

        repeat (6) @(posedge pixel_clk);
        #1;

        check_result("Invalid input", 47, 47, 1, 1);

        // Case 7: Reset both clock domains
        @(negedge pixel_clk);

        sys_reset = 1;
        pixel_reset = 1;

        repeat (4) @(negedge pixel_clk);

        check_result("Reset", 0, 0, 0, 0);

        sys_reset = 0;
        pixel_reset = 0;

        // Case 8: Transfer after reset
        send_coordinates(5, 8, 0);
        check_result("Recovery after reset", 5, 8, 0, 1);

        // Test summary
        $display("--------------------------------");
        $display("CoordinateCDC Test Summary");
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
