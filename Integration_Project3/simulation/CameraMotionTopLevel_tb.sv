`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/20/2026 02:56:18 AM
// Design Name: 
// Module Name: CameraMotionTopLevel_tb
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


module CameraMotionTopLevel_tb;

    logic clk = 0;
    logic reset = 1;
    logic csync = 1;
    logic vsync = 1;

    logic [11:0] adc_sample = 12'hC80;
    logic adc_valid = 0;

    logic [7:0] pixel_value;
    logic [5:0] pixel_x, pixel_y;
    logic pixel_valid, frame_end;

    logic [5:0] darkest_x, darkest_y;
    logic darkest_valid, movement_detected;

    int frame_number = 0;
    int pass_count = 0;

    always #5 clk = ~clk;

    CameraMotionTopLevel #(
        .COLS(48),
        .ROWS(48),
        .START_DELAY(1050),
        .WINDOW_END(6050),
        .THRESHOLD(5)
    ) dut (
        .clk(clk),
        .reset(reset),
        .csync(csync),
        .vsync(vsync),
        .adc_sample(adc_sample),
        .adc_valid(adc_valid),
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

    // Continuous ADC sample generation
    initial begin
        forever begin
            repeat (103) @(negedge clk);

            adc_valid = 1;

            // Default brightness is high
            adc_sample = 12'hC80;

            // Place a dark pixel in each frame
            case (frame_number)
                0: if (dut.video_capture.row_count == 5 &&
                       dut.video_capture.pixel_count == 5)
                       adc_sample = 12'h050;

                1: if (dut.video_capture.row_count == 6 &&
                       dut.video_capture.pixel_count == 7)
                       adc_sample = 12'h050;

                2: if (dut.video_capture.row_count == 15 &&
                       dut.video_capture.pixel_count == 20)
                       adc_sample = 12'h050;
            endcase

            @(negedge clk);
            adc_valid = 0;
        end
    end

    task automatic send_vsync;
        @(negedge clk);
        vsync = 0;
        repeat (20) @(negedge clk);
        vsync = 1;
        repeat (10) @(negedge clk);
    endtask

    task automatic send_line;
        @(negedge clk);
        csync = 0;
        repeat (470) @(negedge clk);
        csync = 1;
        repeat (5880) @(negedge clk);
    endtask

    task automatic start_selected_field;
        bit started;
        int attempts;

        started = 0;
        attempts = 0;

        while (!started && attempts < 4) begin
            send_vsync();
            @(negedge clk);

            if (dut.video_capture.state ==
                dut.video_capture.WAIT_LINE)
                started = 1;
            else
                attempts++;
        end

        if (!started)
            $fatal(1, "Failed to start selected field");
    endtask

    task automatic run_frame(
        input int expected_x,
        input int expected_y,
        input bit expected_movement
    );
        start_selected_field();

        repeat (48)
            send_line();

        // Wait for frame processing to finish
        repeat (10) @(negedge clk);

        if (darkest_x == expected_x &&
            darkest_y == expected_y &&
            movement_detected == expected_movement) begin

            pass_count++;
            $display("PASS: Frame %0d, darkest=(%0d,%0d), movement=%0b",
                     frame_number + 1,
                     darkest_x, darkest_y,
                     movement_detected);
        end
        else begin
            $error("FAIL: Frame %0d, expected=(%0d,%0d), movement=%0b; got=(%0d,%0d), movement=%0b",
                   frame_number + 1,
                   expected_x, expected_y,
                   expected_movement,
                   darkest_x, darkest_y,
                   movement_detected);
        end

        frame_number++;
    endtask

    initial begin
        repeat (5) @(negedge clk);
        reset = 0;

        $display("Starting Camera Motion Integration Test");

        run_frame(5, 5, 0);
        run_frame(7, 6, 0);
        run_frame(20, 15, 1);

        $display("Tests passed: %0d / 3", pass_count);

        if (pass_count == 3)
            $display("ALL INTEGRATION TESTS PASSED");
        else
            $fatal(1, "Integration tests failed");

        $finish;
    end

endmodule
