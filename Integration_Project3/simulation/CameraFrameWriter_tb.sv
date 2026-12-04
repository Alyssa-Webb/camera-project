`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 10:52:11 PM
// Design Name: 
// Module Name: CameraFrameWriter_tb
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


module CameraFrameWriter_tb;

    logic [7:0] pixel_value;
    logic [5:0] pixel_x;
    logic [5:0] pixel_y;
    logic pixel_valid;

    logic write_enable;
    logic [11:0] write_addr;
    logic [7:0] write_data;

    int test_count = 0;
    int pass_count = 0;

    CameraFrameWriter dut (
        .pixel_value(pixel_value),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .pixel_valid(pixel_valid),
        .write_enable(write_enable),
        .write_addr(write_addr),
        .write_data(write_data)
    );

    task automatic check_pixel(
        input string test_name,
        input logic [5:0] x,
        input logic [5:0] y,
        input logic [7:0] value,
        input logic valid,
        input logic [11:0] expected_addr,
        input logic expected_enable
    );

        pixel_x = x;
        pixel_y = y;
        pixel_value = value;
        pixel_valid = valid;

        #10;

        test_count++;

        if (write_enable === expected_enable &&
            write_addr === expected_addr &&
            write_data === (expected_enable ? value : 8'd0)) begin

            pass_count++;

            $display("PASS: %s, address=%0d, data=%0d, enable=%b",
                     test_name, write_addr,
                     write_data, write_enable);
        end
        else begin
            $error("FAIL: %s", test_name);
        end

    endtask

    initial begin

        $display("Starting Camera Frame Writer Test");

        check_pixel("First pixel",
                    0, 0, 100, 1, 0, 1);

        check_pixel("Second pixel",
                    1, 0, 120, 1, 1, 1);

        check_pixel("End of first row",
                    47, 0, 150, 1, 47, 1);

        check_pixel("Start of second row",
                    0, 1, 200, 1, 48, 1);

        check_pixel("Middle pixel",
                    5, 3, 80, 1, 149, 1);

        check_pixel("Last pixel",
                    47, 47, 255, 1, 2303, 1);

        check_pixel("Invalid pixel",
                    5, 3, 100, 0, 0, 0);

        check_pixel("X out of range",
                    48, 0, 100, 1, 0, 0);

        check_pixel("Y out of range",
                    0, 48, 100, 1, 0, 0);

        $display("----------------------------");
        $display("Tests passed: %0d / %0d",
                 pass_count, test_count);

        if (pass_count == test_count)
            $display("ALL FRAME WRITER TESTS PASSED");
        else
            $error("FRAME WRITER TEST FAILED");

        $finish;

    end

endmodule
